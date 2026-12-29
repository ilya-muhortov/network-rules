# network-rules

Редактируйте домены по категориям в [domains/](domains/). MikroTik читает их напрямую. Для Surge скрипт объединяет общие домены и [правила приложений](surge/application.list) в файле [surge/all.list](surge/all.list).

| Список | Что в нём | Где используется |
| --- | --- | --- |
| [ai.list](domains/ai.list) | Claude, Cursor, Grok, ChatGPT и Gemini | Surge и MikroTik |
| [cad.list](domains/cad.list) | Системы автоматизированного проектирования (Autodesk) | Surge и MikroTik |
| [development.list](domains/development.list) | Инструменты разработки, документация и мониторинг | Surge и MikroTik |
| [extra.list](domains/extra.list) | Дополнительные домены роутера | Только MikroTik |
| [google.list](domains/google.list) | Сервисы Google, включая NotebookLM, AI Studio и YouTube | Surge и MikroTik |
| [hosting.list](domains/hosting.list) | Хостинг-провайдеры и VPS | Surge и MikroTik |
| [payments.list](domains/payments.list) | Платёжные сервисы | Surge и MikroTik |
| [services.list](domains/services.list) | Медиа, CDN, аналитика и другие сервисы | Surge и MikroTik |
| [travel.list](domains/travel.list) | Путешествия и бронирование жилья | Surge и MikroTik |
| [application.list](surge/application.list) | Приложения и процессы macOS | Только Surge |

Исходные списки перенесены из [surge-rules](https://github.com/ilya-muhortov/surge-rules/tree/dee27d55afea1c3a3ebd0cbff444bf26f9d20b53/rules).

## Как менять правила

В `domains/*.list` пишите по одному домену на строку. Используйте нижний регистр без пробелов. Пустые строки и комментарии с `#` в начале пропускаются.

| Запись в списке | Что совпадает | В `surge/all.list` | В RouterOS |
| --- | --- | --- | --- |
| `gemini.google.com` | Домен и все поддомены, включая `enterprise.gemini.google.com` | `DOMAIN-SUFFIX,gemini.google.com` | `match-subdomain=yes` |
| `=generativelanguage.googleapis.com` | Только этот хост | `DOMAIN,generativelanguage.googleapis.com` | `match-subdomain=no` |

- [domains/extra.list](domains/extra.list) читает только MikroTik. Сборка проверяет этот файл на ошибки и повторы, но исключает его из `surge/all.list`.
- Новый файл `domains/*.list` попадёт в общую сборку Surge автоматически. Для MikroTik добавьте путь в `ruleFiles` в скрипте и обновите его на роутере.
- В каждом списке должен быть хотя бы один домен. Не повторяйте одинаковые имена, в том числе с разными префиксами. Для загрузки через MikroTik размер каждого файла должен быть меньше [63 КиБ](https://manual.mikrotik.com/docs/7.25/cli-reference/tool/fetch/).
- [Правила для процессов](https://manual.nssurge.com/rules/process.html) добавляйте в `surge/application.list` в формате Surge. Сохраняйте регистр пути. Для пакета приложения подходит `PROCESS-NAME,/Applications/Telegram.app/`, для пути с номером версии — `PROCESS-NAME,/opt/homebrew/Cellar/lima/*/bin/limactl`.

## Сборка и публикация

Из корня проекта в ветке `main` запустите [Task](Taskfile.yml). Нужны Python 3, Git и доступ на запись в `origin`.

```sh
task push
```

Команда пересобирает `surge/all.list`, создаёт коммит с изменениями списков, скриптов, `Taskfile.yml`, `README.md` и `.gitignore` и отправляет `main` в `origin`. Для своего сообщения используйте `task push MSG="Добавить домены хостинга"`. Если отправка не удалась, повторите `task push`. Без новых изменений команда пропустит коммит и повторит отправку.

| Действие | С Task | Без Task |
| --- | --- | --- |
| Пересобрать список локально | `task build` | `python3 scripts/build-surge-all.py` |
| Проверить списки и актуальность сборки без перезаписи | `task check` | `python3 scripts/build-surge-all.py --check` |

## Surge

Подключайте [готовый список](surge/all.list) в разделе `[Rule]` перед `FINAL`. Замените `Belgium` на свою политику. URL заработает после публикации в публичной ветке `main`.

```ini
RULE-SET,https://raw.githubusercontent.com/ilya-muhortov/network-rules/main/surge/all.list,Belgium
```

На Mac можно указать полный путь к локальному файлу вместо URL, например `RULE-SET,/путь/к/network-rules/surge/all.list,Belgium`. Если раньше вы подключали отдельные категории, замените их этим [набором правил](https://manual.nssurge.com/rules/ruleset.html). В него уже входят приложения. Исходные файлы в `domains/` используют упрощённый формат.

## MikroTik RouterOS 7.25

[Скрипт синхронизации](mikrotik/sync-via-proxy.rsc) создаёт записи DNS типа `FWD` с `forward-to=google-doh` и `address-list=via-proxy`. Клиенты должны использовать DNS роутера. Для направления трафика через прокси на роутере уже должно быть настроено правило, которое использует список `via-proxy`. Скрипт не меняет NAT и маршруты. [Как RouterOS заполняет список адресов](https://manual.mikrotik.com/docs/network-management/dns/#use-domain-names-in-firewall-rules)

**При обновлении** замените код установленного скрипта перед следующей синхронизацией. Новая версия читает короткие записи из `domains/`, включая `domains/extra.list`. При локальном использовании скопируйте на роутер всю папку `domains/` и сохраните `baseUrl` пустым.

### Первый запуск

1. Проверьте, что DNS-форвардер `google-doh` существует и включён.

   ```routeros
   /ip/dns/forwarders/print detail where name="google-doh"
   ```

   Если его ещё нет, создайте один раз.

   ```routeros
   /ip/dns/forwarders/add name=google-doh doh-servers="https://dns.google/dns-query" verify-doh-cert=yes disabled=no
   ```

2. Выберите источник списков и загрузите `sync-via-proxy.rsc` в корень **WinBox → Files**.

   - **GitHub.** Опубликуйте файлы в публичной ветке `main` репозитория `ilya-muhortov/network-rules`. Если адрес отличается, измените `baseUrl` в скрипте, сохранив завершающий `/`.
   - **Локальные файлы.** В копии скрипта укажите `:local baseUrl ""`. В корень **Files** также скопируйте папку `domains/`. При обновлении замените списки на роутере и запустите скрипт повторно.

3. Проверьте синтаксис, импортируйте скрипт один раз и запустите его вручную. Импорт сам по себе DNS не меняет.

   ```routeros
   /import file-name=sync-via-proxy.rsc verbose=yes dry-run
   /import file-name=sync-via-proxy.rsc
   /system/script/run sync-via-proxy
   /ip/dns/static/print detail where comment="github:via-proxy"
   ```

   Если `sync-via-proxy` уже установлен, обновите его поле **Source** в **System → Scripts** содержимым блока `source={...}` без внешних фигурных скобок. Для обычного обновления доменов достаточно команды `/system/script/run sync-via-proxy`.

4. Проверьте `skipped`. Записи с совпадающим именем без метки `github:via-proxy` останутся как есть. В частности, правила из старого `via-proxy.rsc` могут быть без `forward-to`. Чтобы передать конкретную запись под управление скрипта, проверьте её в **IP → DNS → Static**, поставьте ей комментарий `github:via-proxy` и повторите запуск.

### Ежечасная синхронизация с GitHub

После успешного ручного запуска добавьте задание один раз.

```routeros
/system/scheduler/add name=sync-via-proxy interval=1h on-event=sync-via-proxy policy=read,write,test
```

Скрипт проверяет все списки до изменения DNS. Если хотя бы один не загрузился, пуст, содержит ошибку или повтор домена, синхронизация прерывается. При удалении домена из списков удаляется только запись `FWD` с комментарием `github:via-proxy`. Этот комментарий зарезервирован для синхронизации.
