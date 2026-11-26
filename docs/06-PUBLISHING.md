# 06 — Перед публикацией на GitHub

## Чек-лист

1. Убедитесь, что в корне лежит `LICENSE` с **CC BY-SA 4.0** — это единая лицензия всего репозитория.
2. Убедитесь, что в репозитории нет:
   - `ag_unlocker`, `ag_proxy`, `language_server`, `*.exe`, `*.bak`, `*.agtmp`;
   - реального `license_key` из `settings.json`;
   - `csrf_token`, `host_bridge_token`, токенов из cmdline;
   - логов с IP/токенами.
3. Не копируйте дословно `README.md` / `src/*` / `LICENSE` upstream. Ссылка — можно, копия — нет.
4. В описании репозитория укажите:
   `Unofficial guide. Not affiliated with the upstream Antigravity Unlocker author.`
5. Лицензия уже выбрана: **CC BY-SA 4.0** (`LICENSE`) для всего репозитория. отдельные файлы лицензий не нужны.

## Пример first commit

```bash
cd /home/main/Downloads/Antigravity-unlocker
git init
git add .
git status --short     # проверьте, что нет бинарников и ключей
git commit -m "docs: add Linux/Windows guide from patch to DNS"
git branch -M main
git remote add origin https://github.com/ext512/Antigravity-patcher-guide.git
git push -u origin main
```

## Важное предупреждение

Upstream-лицензия запрещает публичный хостинг модифицированных версий и производных работ. Этот репозиторий — описание действий и оригинальные сценарии, а не форк upstream. Если вы считаете, что публикация гайда попадает под ограничение, получите письменное разрешение автора перед public push.
