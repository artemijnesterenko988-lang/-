# MultiCompiler

Мобильная среда разработки на Lua / LÖVE2Droid с гибридной архитектурой.

## Клиент
- Локальные SAVE / OPEN / NEW.
- Lua, Java и C# вкладки.
- Supabase email/password регистрация и вход (требуют LuaSocket, LuaSec и dkjson в Android runtime).
- Облачное сохранение проектов.
- BUILD для Java/C# отправляет задание в Supabase очередь; STATUS проверяет состояние и открывает подписанную ссылку APK после успешной сборки.
- Lua BUILD пока выполняет только проверку синтаксиса; LÖVE Android упаковщик ещё не реализован.

## Сервер
- Supabase Auth + RLS.
- Edge Functions: `project-sync`, `enqueue-build`, `get-build-download`.
- Private Storage bucket `mc-builds`.
- GitHub Actions worker опрашивает очередь каждые 5 минут и собирает Java Gradle / .NET Android проекты, если передан полный проект с `build.gradle` или `.csproj`.

## Настройка
1. Откройте `client/CLOUD_SETUP.md` и проверьте наличие LuaSocket, LuaSec и dkjson в LÖVE2Droid.
2. Убедитесь, что `client/cloud_config.lua` содержит только публичный Supabase publishable key. Секретный/service_role ключ запрещено добавлять в клиент.
3. В GitHub Actions secrets добавьте `SUPABASE_URL` и `SUPABASE_SERVICE_ROLE_KEY`. Секретный ключ не присылайте в чат и не добавляйте в исходники.
4. Запускайте проект из папки `client/` в LÖVE2Droid.

## Честные ограничения
- Мобильная HTTPS-связка не проверена на физическом Android устройстве.
- Refresh token хранится только в памяти; после перезапуска нужен повторный вход.
- Экран облачного списка пока показывает список в консоли, но не предоставляет полноценный браузер/импорт проектов.
- Java/C# worker требует полный Android-проект. Текущие стартовые фрагменты Main.java / Program.cs сами по себе не являются полноценными Android-проектами.
- Lua APK packaging и сквозной тест установки APK ещё не готовы.
