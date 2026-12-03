# MultiCompiler

Мобильная среда разработки на Lua / LÖVE2Droid с гибридной архитектурой.

## Сейчас в репозитории
- `client/` — приложение LÖVE2Droid с локальным SAVE / OPEN / NEW и модулем Supabase Auth / cloud API.
- `templates/` — стартовые шаблоны Java и C#.
- `scripts/` — облачный worker сборки APK.
- `supabase/` — SQL-схема и Edge Functions `enqueue-build`, `get-build-download`, `project-sync`.
- `.github/workflows/` — проверки и основа CI.

## Запуск клиента
1. Скопируйте содержимое `client/` в папку проекта LÖVE2Droid.
2. Откройте проект в LÖVE2Droid.
3. Нажмите Run.

## Состояние этапа 6
Добавлен `client/cloud.lua`: email/password signup, sign-in, refresh token, sign-out и API списка/сохранения/удаления проектов. Добавлен пример конфигурации и инструкция по зависимостям.

Важно: модуль пока не подключён к экрану редактора. Для HTTPS в Android LÖVE runtime должны присутствовать LuaSocket, LuaSec и dkjson; наличие этих модулей в вашей сборке LÖVE2Droid ещё не проверено. Токены пока хранятся только в памяти, поэтому после перезапуска потребуется войти снова. Не используйте секретный/service_role ключ в приложении.

## Сборка APK
Кнопка BUILD пока не связана с Edge Function и GitHub Actions. Автоматический dispatch, Lua-to-APK упаковка и сквозной тест ещё не готовы. Java требует Android SDK + Gradle, C# — .NET Android workload, Lua — Android runtime LÖVE и отдельную упаковку проекта.
