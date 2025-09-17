#!/bin/bash

# Supabase Schema Kurulum Scripti
# Obscuro Mobile App

echo "🚀 Supabase Schema Kurulumu Başlıyor..."

# Environment variables
SUPABASE_URL="https://gloozhtwnlqefexmnvlu.supabase.co"
SUPABASE_ANON_KEY="eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imdsb296aHR3bmxxZWZleG1udmx1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTUxMDEzOTAsImV4cCI6MjA3MDY3NzM5MH0.PcqcM0fsQmUSpRikEwZN8j8ehc31ytppoiyaW2iJblI"

echo "📋 Supabase URL: $SUPABASE_URL"

# Önce exec_sql RPC'sinin var olduğunu kontrol et
echo "🔍 exec_sql RPC fonksiyonu kontrol ediliyor..."
RPC_CHECK=$(curl -s -X GET "$SUPABASE_URL/rest/v1/rpc/exec_sql" \
  -H "apikey: $SUPABASE_ANON_KEY" \
  -H "Authorization: Bearer $SUPABASE_ANON_KEY")

if [[ $RPC_CHECK == *"Could not find the function"* ]]; then
  echo "❌ exec_sql RPC fonksiyonu bulunamadı!"
  echo "📋 Önce Supabase Dashboard'da exec_sql RPC'sini kurun:"
  echo "🌐 https://gloozhtwnlqefexmnvlu.supabase.co/project/default/editor"
  echo ""
  echo "SQL Editor'da şunu çalıştırın:"
  echo "CREATE OR REPLACE FUNCTION exec_sql(sql text) RETURNS text LANGUAGE plpgsql SECURITY DEFINER AS \$\$ BEGIN EXECUTE sql; RETURN 'SQL executed successfully'; EXCEPTION WHEN OTHERS THEN RETURN 'Error: ' || SQLERRM; END; \$\$;"
  echo ""
  echo "Sonra bu script'i tekrar çalıştırın."
  exit 1
fi

echo "✅ exec_sql RPC fonksiyonu bulundu!"

# Schema dosyalarını sırayla çalıştır
echo "📊 1. Ana Schema kuruluyor..."
RESPONSE1=$(curl -s -X POST "$SUPABASE_URL/rest/v1/rpc/exec_sql" \
  -H "apikey: $SUPABASE_ANON_KEY" \
  -H "Authorization: Bearer $SUPABASE_ANON_KEY" \
  -H "Content-Type: application/json" \
  -d "{\"sql\": \"$(cat supabase_schema.sql | tr '\n' ' ' | sed 's/\"/\\\"/g')\"}")
echo "Sonuç: $RESPONSE1"

echo "📊 2. XP System Schema kuruluyor..."
RESPONSE2=$(curl -s -X POST "$SUPABASE_URL/rest/v1/rpc/exec_sql" \
  -H "apikey: $SUPABASE_ANON_KEY" \
  -H "Authorization: Bearer $SUPABASE_ANON_KEY" \
  -H "Content-Type: application/json" \
  -d "{\"sql\": \"$(cat supabase_xp_system_schema.sql | tr '\n' ' ' | sed 's/\"/\\\"/g')\"}")
echo "Sonuç: $RESPONSE2"

echo "📊 3. Tasks Schema kuruluyor..."
RESPONSE3=$(curl -s -X POST "$SUPABASE_URL/rest/v1/rpc/exec_sql" \
  -H "apikey: $SUPABASE_ANON_KEY" \
  -H "Authorization: Bearer $SUPABASE_ANON_KEY" \
  -H "Content-Type: application/json" \
  -d "{\"sql\": \"$(cat supabase_extended_tasks_schema.sql | tr '\n' ' ' | sed 's/\"/\\\"/g')\"}")
echo "Sonuç: $RESPONSE3"

echo "📊 4. Badges Schema kuruluyor..."
RESPONSE4=$(curl -s -X POST "$SUPABASE_URL/rest/v1/rpc/exec_sql" \
  -H "apikey: $SUPABASE_ANON_KEY" \
  -H "Authorization: Bearer $SUPABASE_ANON_KEY" \
  -H "Content-Type: application/json" \
  -d "{\"sql\": \"$(cat supabase_extended_badges_schema.sql | tr '\n' ' ' | sed 's/\"/\\\"/g')\"}")
echo "Sonuç: $RESPONSE4"

echo "📊 5. Admin Dashboard Schema kuruluyor..."
RESPONSE5=$(curl -s -X POST "$SUPABASE_URL/rest/v1/rpc/exec_sql" \
  -H "apikey: $SUPABASE_ANON_KEY" \
  -H "Authorization: Bearer $SUPABASE_ANON_KEY" \
  -H "Content-Type: application/json" \
  -d "{\"sql\": \"$(cat supabase_admin_dashboard_schema.sql | tr '\n' ' ' | sed 's/\"/\\\"/g')\"}")
echo "Sonuç: $RESPONSE5"

echo "📊 6. Advanced Admin Schema kuruluyor..."
RESPONSE6=$(curl -s -X POST "$SUPABASE_URL/rest/v1/rpc/exec_sql" \
  -H "apikey: $SUPABASE_ANON_KEY" \
  -H "Authorization: Bearer $SUPABASE_ANON_KEY" \
  -H "Content-Type: application/json" \
  -d "{\"sql\": \"$(cat supabase_admin_advanced_schema.sql | tr '\n' ' ' | sed 's/\"/\\\"/g')\"}")
echo "Sonuç: $RESPONSE6"

echo "✅ Schema kurulumu tamamlandı!"
echo "🔍 Supabase Dashboard'da tabloları kontrol edin"
echo "🌐 https://gloozhtwnlqefexmnvlu.supabase.co/project/default/editor"
