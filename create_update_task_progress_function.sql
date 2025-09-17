-- Drop existing function if it exists
DROP FUNCTION IF EXISTS public.update_task_progress(p_action TEXT, p_count INTEGER, p_user_id UUID);

-- Create update_task_progress function
CREATE OR REPLACE FUNCTION public.update_task_progress(
    p_action TEXT,
    p_count INTEGER DEFAULT 1,
    p_user_id UUID DEFAULT NULL
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_user_id UUID;
    v_task_id INTEGER;
    v_current_progress INTEGER;
    v_task_xp INTEGER;
    v_result JSON;
BEGIN
    -- Get user ID from parameter or current user
    IF p_user_id IS NULL THEN
        v_user_id := auth.uid();
    ELSE
        v_user_id := p_user_id;
    END IF;
    
    -- Validate user ID
    IF v_user_id IS NULL THEN
        RETURN json_build_object(
            'success', false,
            'error', 'User ID is required'
        );
    END IF;
    
    -- Find task based on action
    SELECT id, xp_reward INTO v_task_id, v_task_xp
    FROM public.tasks 
    WHERE LOWER(title) LIKE '%' || LOWER(p_action) || '%'
    AND is_active = true
    LIMIT 1;
    
    -- If no task found, create a generic one
    IF v_task_id IS NULL THEN
        INSERT INTO public.tasks (title, description, xp_reward, category_id, is_active)
        VALUES (
            'Custom Action: ' || p_action,
            'Automatically created task for action: ' || p_action,
            10, -- Default XP
            1,  -- Default category
            true
        )
        RETURNING id, xp_reward INTO v_task_id, v_task_xp;
    END IF;
    
    -- Check if user already has this task
    SELECT COALESCE(progress, 0) INTO v_current_progress
    FROM public.user_tasks 
    WHERE user_id = v_user_id AND task_id = v_task_id;
    
    -- Update or insert user task progress
    IF v_current_progress IS NULL THEN
        -- Insert new user task
        INSERT INTO public.user_tasks (user_id, task_id, progress, xp_earned, created_at)
        VALUES (v_user_id, v_task_id, p_count, 0, NOW());
        
        v_current_progress := p_count;
    ELSE
        -- Update existing progress
        UPDATE public.user_tasks 
        SET progress = progress + p_count,
            updated_at = NOW()
        WHERE user_id = v_user_id AND task_id = v_task_id;
        
        v_current_progress := v_current_progress + p_count;
    END IF;
    
    -- Check if task is completed (progress >= 1)
    IF v_current_progress >= 1 THEN
        -- Mark as completed if not already
        UPDATE public.user_tasks 
        SET completed_at = NOW(),
            xp_earned = v_task_xp
        WHERE user_id = v_user_id AND task_id = v_task_id
        AND completed_at IS NULL;
        
        -- Award XP to user
        PERFORM public.award_xp(v_task_xp, 'Task completed: ' || p_action, 'task_completion', v_user_id);
        
        v_result := json_build_object(
            'success', true,
            'task_completed', true,
            'xp_awarded', v_task_xp,
            'total_progress', v_current_progress,
            'message', 'Task completed and XP awarded!'
        );
    ELSE
        v_result := json_build_object(
            'success', true,
            'task_completed', false,
            'progress', v_current_progress,
            'message', 'Task progress updated'
        );
    END IF;
    
    RETURN v_result;
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'error', SQLERRM,
            'detail', SQLSTATE
        );
END;
$$;

-- Grant execute permission to authenticated users
GRANT EXECUTE ON FUNCTION public.update_task_progress(TEXT, INTEGER, UUID) TO authenticated;

-- Grant execute permission to anon users (if needed)
GRANT EXECUTE ON FUNCTION public.update_task_progress(TEXT, INTEGER, UUID) TO anon;

-- Add comment
COMMENT ON FUNCTION public.update_task_progress(TEXT, INTEGER, UUID) IS 
'Updates task progress for a user based on action. Creates tasks automatically if they don''t exist. Awards XP when tasks are completed.';
