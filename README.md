# network-rules

Surge и MikroTik используют общие доменные списки. Для Surge можно подключить [все категории одним файлом](surge/all.list) или выбрать их по отдельности.

| Список | Что в нём | Где используется |
| --- | --- | --- |
| [ai.list](surge/ai.list) | ИИ-сервисы, API и хранилища файлов | Surge и MikroTik |
| [cad.list](surge/cad.list) | Системы автоматизированного проектирования (Autodesk) | Surge и MikroTik |
| [development.list](surge/development.list) | Инструменты разработки, документация и мониторинг | Surge и MikroTik |
| [google.list](surge/google.list) | Сервисы Google, включая Gemini, NotebookLM, AI Studio и YouTube | Surge и MikroTik |
| [hosting.list](surge/hosting.list) | Хостинг-провайдеры и VPS | Surge и MikroTik |
| [payments.list](surge/payments.list) | Платёжные сервисы | Surge и MikroTik |
| [services.list](surge/services.list) | Медиа, CDN, аналитика и другие сервисы | Surge и MikroTik |
| [travel.list](surge/travel.list) | Путешествия и бронирование жилья | Surge и MikroTik |
| [applications.list](surge/applications.list) | Приложения и процессы macOS | Только Surge |
| [extra.list](mikrotik/extra.list) | Дополнительные домены роутера | Только MikroTik |

Исходные пять списков перенесены из [surge-rules](https://github.com/ilya-muhortov/surge-rules/tree/dee27d55afea1c3a3ebd0cbff444bf26f9d20b53/rules). При переходе со старых URL замените `surge-rules/main/rules/` на `network-rules/main/surge/` после публикации файлов.

При обновлении замените `surge/youtube.list` на `surge/google.list` в профиле Surge и в `ruleFiles` установленного скрипта MikroTik. Новый список объединяет YouTube и домены Google из `ai.list` и `services.list`. Правила хостинг-провайдеров находятся в `surge/hosting.list`.

## Surge

### Все категории одной строкой

Добавьте в раздел `[Rule]` перед `FINAL` одну строку вместо отдельных списков. Замените `Belgium` на имя своей политики. URL заработает после публикации файлов в публичной ветке `main`.

```ini
RULE-SET,https://raw.githubusercontent.com/ilya-muhortov/network-rules/main/surge/all.list,Belgium
```

Для локального подключения на Mac укажите полный путь к файлу вместо URL. Например, `RULE-SET,/путь/к/network-rules/surge/all.list,Belgium`.

`all.list` объединяет все категории из `surge/`, включая правила приложений для macOS. Файл `mikrotik/extra.list` остаётся только на роутере. В скрипте MikroTik используйте исходные доменные списки без `all.list`.

### Отдельные категории

Если для разных категорий нужны разные политики, выберите нужные строки и укажите политику для каждой из них.

```ini
[Rule]
RULE-SET,https://raw.githubusercontent.com/ilya-muhortov/network-rules/main/surge/ai.list,Belgium
RULE-SET,https://raw.githubusercontent.com/ilya-muhortov/network-rules/main/surge/cad.list,Belgium
RULE-SET,https://raw.githubusercontent.com/ilya-muhortov/network-rules/main/surge/development.list,Belgium
RULE-SET,https://raw.githubusercontent.com/ilya-muhortov/network-rules/main/surge/google.list,Belgium
RULE-SET,https://raw.githubusercontent.com/ilya-muhortov/network-rules/main/surge/hosting.list,Belgium
RULE-SET,https://raw.githubusercontent.com/ilya-muhortov/network-rules/main/surge/payments.list,Belgium
RULE-SET,https://raw.githubusercontent.com/ilya-muhortov/network-rules/main/surge/services.list,Belgium
RULE-SET,https://raw.githubusercontent.com/ilya-muhortov/network-rules/main/surge/travel.list,Belgium
RULE-SET,https://raw.githubusercontent.com/ilya-muhortov/network-rules/main/surge/applications.list,Belgium
FINAL,DIRECT
```

Политику задаёт профиль. Сами [наборы правил Surge](https://manual.nssurge.com/rules/ruleset.html) содержат только тип и значение.

## MikroTik RouterOS 7.25

[Скрипт синхронизации](mikrotik/sync-via-proxy.rsc) создаёт записи DNS типа `FWD` с `forward-to=google-doh` и `address-list=via-proxy`. Клиенты должны использовать DNS роутера. Для направления трафика через прокси на роутере уже должно быть настроено правило, которое использует список `via-proxy`. Скрипт не меняет NAT и маршруты. [Как RouterOS заполняет список адресов](https://manual.mikrotik.com/docs/network-management/dns/#use-domain-names-in-firewall-rules)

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
   - **Локальные файлы.** В копии скрипта укажите `:local baseUrl ""`. В корень **Files** также скопируйте папки `surge/` и `mikrotik/` с файлами `.list`. При обновлении замените списки на роутере и запустите скрипт повторно.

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

## Как менять правила

Редактируйте тематические файлы. После изменения, добавления или удаления списка в `surge/` пересоберите `all.list` из корня проекта и включите его в тот же коммит.

```sh
python3 scripts/build-surge-all.py
```

Команда `python3 scripts/build-surge-all.py --check` проверяет актуальность файла без перезаписи.

- `DOMAIN,gemini.google.com` задаёт только указанный хост. В RouterOS поддомены выключены.
- `DOMAIN-SUFFIX,openai.com` включает сам домен и все поддомены. В RouterOS это `match-subdomain=yes`.
- Пишите домены в нижнем регистре, по одному правилу на строку. Пустые строки и строки с `#` в начале пропускаются. Проверьте, что домен ещё не покрыт другим правилом.
- Новый список из `surge/` попадёт в `all.list` при сборке. При раздельном подключении добавьте для него строку `RULE-SET`. Чтобы подключить новый доменный список на MikroTik, добавьте его путь в `ruleFiles` установленного скрипта. При локальной загрузке скопируйте на роутер и сам список.
- Каждый доменный файл должен содержать хотя бы одно правило и занимать меньше [63 КиБ](https://manual.mikrotik.com/docs/7.25/cli-reference/tool/fetch/). Чтобы подключить или исключить целый список на роутере, измените `ruleFiles` в установленном скрипте.
- Добавляйте `PROCESS-NAME` только в `applications.list`. Сохраняйте регистр. Для фиксированного пути к пакету используйте завершающий `/`, например `/Applications/Telegram.app/`. Если каталог меняется с версией, используйте шаблон полного пути, например `/opt/homebrew/Cellar/lima/*/bin/limactl` или `/*/Autodesk Fusion.app/*`. [Правила для процессов в Surge](https://manual.nssurge.com/rules/process.html)
