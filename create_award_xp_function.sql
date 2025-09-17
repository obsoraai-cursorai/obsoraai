-- 🔥 CREATE AWARD_XP FUNCTION
-- This function is missing and causing video save failures

-- Drop if exists (clean start)
DROP FUNCTION IF EXISTS award_xp(integer, text, text, text);

-- Create the award_xp function
CREATE OR REPLACE FUNCTION award_xp(
    p_amount INTEGER,
    p_description TEXT,
    p_source TEXT,
    p_user_id TEXT
)
RETURNS TABLE(
    success BOOLEAN,
    message TEXT,
    new_total_xp INTEGER,
    level_up BOOLEAN,
    new_level INTEGER
) AS $$
DECLARE
    v_current_xp INTEGER;
    v_current_level INTEGER;
    v_new_total_xp INTEGER;
    v_new_level INTEGER;
    v_level_up BOOLEAN := FALSE;
BEGIN
    -- Get current user XP and level
    SELECT 
        COALESCE(total_xp_earned, 0),
        COALESCE(current_level, 1)
    INTO v_current_xp, v_current_level
    FROM user_levels 
    WHERE user_id = p_user_id::UUID;
    
    -- If user doesn't have a level record, create one
    IF v_current_xp IS NULL THEN
        INSERT INTO user_levels (user_id, current_level, total_xp_earned)
        VALUES (p_user_id::UUID, 1, 0)
        ON CONFLICT (user_id) DO NOTHING;
        
        v_current_xp := 0;
        v_current_level := 1;
    END IF;
    
    -- Calculate new XP and level
    v_new_total_xp := v_current_xp + p_amount;
    
    -- Find new level based on XP
    SELECT 
        COALESCE(MAX(level_number), 1)
    INTO v_new_level
    FROM levels 
    WHERE xp_required <= v_new_total_xp;
    
    -- Check if level up occurred
    IF v_new_level > v_current_level THEN
        v_level_up := TRUE;
    END IF;
    
    -- Update user level and XP
    UPDATE user_levels 
    SET 
        total_xp_earned = v_new_total_xp,
        current_level = v_new_level,
        updated_at = NOW()
    WHERE user_id = p_user_id::UUID;
    
    -- Log XP transaction (optional - you can create an xp_transactions table later)
    -- INSERT INTO xp_transactions (user_id, amount, description, source, created_at)
    -- VALUES (p_user_id::UUID, p_amount, p_description, p_source, NOW());
    
    -- Return success
    RETURN QUERY SELECT 
        TRUE as success,
        CASE 
            WHEN v_level_up THEN 
                format('Level up! You are now level %s!', v_new_level)
            ELSE 
                format('XP awarded successfully! +%s XP', p_amount)
        END as message,
        v_new_total_xp as new_total_xp,
        v_level_up as level_up,
        v_new_level as new_level;
        
EXCEPTION
    WHEN OTHERS THEN
        -- Return error
        RETURN QUERY SELECT 
            FALSE as success,
            format('Failed to award XP: %s', SQLERRM) as message,
            0 as new_total_xp,
            FALSE as level_up,
            0 as new_level;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION award_xp(integer, text, text, text) TO anon, authenticated;

-- Test the function
SELECT 'award_xp function created successfully!' as status;

-- Verify the function exists
SELECT 
    proname as function_name,
    proargtypes::regtype[] as parameter_types
FROM pg_proc 
WHERE proname = 'award_xp';
