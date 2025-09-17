-- exec_sql RPC Fonksiyonu Oluştur
-- Bu fonksiyon SQL komutlarını çalıştırmak için kullanılacak

-- Fonksiyonu oluştur
CREATE OR REPLACE FUNCTION exec_sql(sql text)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  -- SQL komutunu çalıştır
  EXECUTE sql;
  RETURN 'SQL executed successfully';
EXCEPTION
  WHEN OTHERS THEN
    RETURN 'Error: ' || SQLERRM;
END;
$$;

-- Fonksiyonu public schema'ya ekle
GRANT EXECUTE ON FUNCTION exec_sql(text) TO anon;
GRANT EXECUTE ON FUNCTION exec_sql(text) TO authenticated;
GRANT EXECUTE ON FUNCTION exec_sql(text) TO service_role;

-- Fonksiyonun varlığını kontrol et
SELECT 'exec_sql RPC function created successfully' as status;
