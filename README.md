# MultiCompiler

Мобильная среда разработки на Lua / LÖVE2Droid с гибридной архитектурой.

## Сейчас в репозитории
- `client/` — приложение LÖVE2Droid (Lua) с локальным SAVE / OPEN / NEW.
- `templates/` — стартовые шаблоны проектов Java и C#.
- `server/` — описание облачного API сборки.
- `supabase/` — SQL-схема и Edge Functions `enqueue-build`, `get-build-download`.
- `.github/workflows/` — проверки и основа CI.

## Запуск клиента
1. Скопируйте содержимое `client/` в папку проекта LÖVE2Droid.
2. Откройте проект в LÖVE2Droid.
3. Нажмите Run.

## Текущий статус
- Supabase: таблицы проектов, заданий и артефактов созданы с RLS; развёрнута JWT-защищённая функция `project-sync`.
- Edge Function `enqueue-build` развёрнута; принимает авторизованные запросы и ставит задания в очередь.
- GitHub Actions: Lua syntax validation и ручной APK workflow для готовых Java / .NET Android проектов.
- Figma: экран мобильной IDE создан как редактируемые слои.

## Этап 4: локальные проекты\n- SAVE / OPEN / NEW работают через `love.filesystem` в папке приложения.\n- API облачной синхронизации развёрнут; мобильный HTTPS-транспорт и экран входа ещё не подключены.\n\n## Состояние сборки APK
Кнопка BUILD в мобильном клиенте пока не связана с Edge Function и GitHub Actions. Автоматический dispatch, Lua-to-APK упаковка и сквозной тест ещё не готовы.
Java требует Android SDK + Gradle, C# — .NET Android workload, Lua — Android runtime LÖVE и отдельную упаковку проекта. Не вставляйте секретные ключи Supabase в клиент.

## План
1. Редактор и сохранение проектов.
2. Авторизация и безопасное API заданий сборки.
3. GitHub Actions workers для Java / C# / Lua.
4. Возврат APK как артефакта сборки.
