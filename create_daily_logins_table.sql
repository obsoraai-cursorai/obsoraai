-- Create missing daily_logins table
CREATE TABLE IF NOT EXISTS daily_logins (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    login_date DATE DEFAULT CURRENT_DATE,
    login_time TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes
CREATE INDEX IF NOT EXISTS idx_daily_logins_user_id ON daily_logins(user_id);
CREATE INDEX IF NOT EXISTS idx_daily_logins_date ON daily_logins(login_date);
CREATE INDEX IF NOT EXISTS idx_daily_logins_user_date ON daily_logins(user_id, login_date);

-- Enable RLS
ALTER TABLE daily_logins ENABLE ROW LEVEL SECURITY;

-- Create policies
CREATE POLICY "Users can view own daily logins" ON daily_logins
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own daily logins" ON daily_logins
    FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Insert sample data for existing users (if any)
INSERT INTO daily_logins (user_id, login_date)
SELECT id, CURRENT_DATE FROM auth.users
WHERE id NOT IN (SELECT DISTINCT user_id FROM daily_logins WHERE login_date = CURRENT_DATE)
ON CONFLICT DO NOTHING;

