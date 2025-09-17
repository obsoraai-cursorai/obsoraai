-- 🔥 USER DATA INITIALIZATION SCRIPT
-- This script will create necessary user records for the current authenticated user

-- 1. User ID: da09606e-3030-4fed-bd02-4f0e0db1d793 (osman@osman.com)
-- This script will create necessary user records for the authenticated user

-- 2. Initialize user level data
INSERT INTO user_levels (user_id, current_level, total_xp_earned)
SELECT 
    'da09606e-3030-4fed-bd02-4f0e0db1d793'::UUID, -- osman@osman.com
    1,
    0
WHERE NOT EXISTS (
    SELECT 1 FROM user_levels 
    WHERE user_id = 'da09606e-3030-4fed-bd02-4f0e0db1d793'::UUID
);

-- 3. Initialize daily streak data
INSERT INTO daily_streaks (user_id, current_streak, longest_streak, last_login_date)
SELECT 
    'da09606e-3030-4fed-bd02-4f0e0db1d793'::UUID, -- osman@osman.com
    0,
    0,
    CURRENT_DATE
WHERE NOT EXISTS (
    SELECT 1 FROM daily_streaks 
    WHERE user_id = 'da09606e-3030-4fed-bd02-4f0e0db1d793'::UUID
);

-- 4. Record today's login
INSERT INTO daily_logins (user_id, login_date)
SELECT 
    'da09606e-3030-4fed-bd02-4f0e0db1d793'::UUID, -- osman@osman.com
    CURRENT_DATE
WHERE NOT EXISTS (
    SELECT 1 FROM daily_logins 
    WHERE user_id = 'da09606e-3030-4fed-bd02-4f0e0db1d793'::UUID 
    AND login_date = CURRENT_DATE
);

-- 5. Verify the data was created
SELECT 
    'User Level Data' as data_type,
    ul.current_level,
    ul.total_xp_earned
FROM user_levels ul 
WHERE ul.user_id = 'da09606e-3030-4fed-bd02-4f0e0db1d793'::UUID

UNION ALL

SELECT 
    'Daily Streak Data' as data_type,
    ds.current_streak,
    ds.longest_streak
FROM daily_streaks ds 
WHERE ds.user_id = 'da09606e-3030-4fed-bd02-4f0e0db1d793'::UUID

UNION ALL

SELECT 
    'Today Login' as data_type,
    COUNT(*)::INTEGER,
    0
FROM daily_logins dl 
WHERE dl.user_id = 'da09606e-3030-4fed-bd02-4f0e0db1d793'::UUID 
AND dl.login_date = CURRENT_DATE;
