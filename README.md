# network-rules

В [domains/](domains/) хранятся доменные правила по категориям. Для Surge скрипт объединяет их с [правилами приложений](surge/application.list) в одном файле [surge/all.list](surge/all.list). MikroTik читает доменные списки напрямую.

| Список | Что в нём | Где используется |
| --- | --- | --- |
| [ai.list](domains/ai.list) | ИИ-сервисы, API и хранилища файлов | Surge и MikroTik |
| [cad.list](domains/cad.list) | Системы автоматизированного проектирования (Autodesk) | Surge и MikroTik |
| [development.list](domains/development.list) | Инструменты разработки, документация и мониторинг | Surge и MikroTik |
| [google.list](domains/google.list) | Сервисы Google, включая Gemini, NotebookLM, AI Studio и YouTube | Surge и MikroTik |
| [hosting.list](domains/hosting.list) | Хостинг-провайдеры и VPS | Surge и MikroTik |
| [payments.list](domains/payments.list) | Платёжные сервисы | Surge и MikroTik |
| [services.list](domains/services.list) | Медиа, CDN, аналитика и другие сервисы | Surge и MikroTik |
| [travel.list](domains/travel.list) | Путешествия и бронирование жилья | Surge и MikroTik |
| [application.list](surge/application.list) | Приложения и процессы macOS | Только Surge |
| [extra.list](mikrotik/extra.list) | Дополнительные домены роутера | Только MikroTik |

Исходные списки перенесены из [surge-rules](https://github.com/ilya-muhortov/surge-rules/tree/dee27d55afea1c3a3ebd0cbff444bf26f9d20b53/rules).

При обновлении адрес `surge/all.list` остаётся прежним. Для отдельных категорий замените префикс `surge/` на `domains/` в профиле Surge и в `ruleFiles` установленного скрипта MikroTik. YouTube входит в `domains/google.list`. Отдельный список приложений теперь доступен по пути `surge/application.list`.

## Surge

### Все категории одной строкой

Добавьте в раздел `[Rule]` перед `FINAL` одну строку вместо отдельных списков. Замените `Belgium` на имя своей политики. URL заработает после публикации файлов в публичной ветке `main`.

```ini
RULE-SET,https://raw.githubusercontent.com/ilya-muhortov/network-rules/main/surge/all.list,Belgium
```

Для локального подключения на Mac укажите полный путь к файлу вместо URL. Например, `RULE-SET,/путь/к/network-rules/surge/all.list,Belgium`.

В `surge/all.list` уже входят правила из `surge/application.list`. Файл `mikrotik/extra.list` используется только на роутере.

### Отдельные категории

Если для разных категорий нужны разные политики, выберите нужные строки и укажите политику для каждой из них.

```ini
[Rule]
RULE-SET,https://raw.githubusercontent.com/ilya-muhortov/network-rules/main/domains/ai.list,Belgium
RULE-SET,https://raw.githubusercontent.com/ilya-muhortov/network-rules/main/domains/cad.list,Belgium
RULE-SET,https://raw.githubusercontent.com/ilya-muhortov/network-rules/main/domains/development.list,Belgium
RULE-SET,https://raw.githubusercontent.com/ilya-muhortov/network-rules/main/domains/google.list,Belgium
RULE-SET,https://raw.githubusercontent.com/ilya-muhortov/network-rules/main/domains/hosting.list,Belgium
RULE-SET,https://raw.githubusercontent.com/ilya-muhortov/network-rules/main/domains/payments.list,Belgium
RULE-SET,https://raw.githubusercontent.com/ilya-muhortov/network-rules/main/domains/services.list,Belgium
RULE-SET,https://raw.githubusercontent.com/ilya-muhortov/network-rules/main/domains/travel.list,Belgium
RULE-SET,https://raw.githubusercontent.com/ilya-muhortov/network-rules/main/surge/application.list,Belgium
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
   - **Локальные файлы.** В копии скрипта укажите `:local baseUrl ""`. В корень **Files** также скопируйте папку `domains/` и файл `mikrotik/extra.list` с сохранением пути. При обновлении замените списки на роутере и запустите скрипт повторно.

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

Редактируйте домены в `domains/*.list`, а правила приложений в `surge/application.list`. После изменений пересоберите `surge/all.list` из корня проекта и включите его в тот же коммит.

```sh
python3 scripts/build-surge-all.py
```

Команда `python3 scripts/build-surge-all.py --check` проверяет актуальность файла без перезаписи.

- `DOMAIN,gemini.google.com` задаёт только указанный хост. В RouterOS поддомены выключены.
- `DOMAIN-SUFFIX,openai.com` включает сам домен и все поддомены. В RouterOS это `match-subdomain=yes`.
- Пишите домены в нижнем регистре, по одному правилу на строку. Пустые строки и строки с `#` в начале пропускаются. Проверьте, что домен ещё не покрыт другим правилом.
- Новый список из `domains/` попадёт в `all.list` при сборке. При раздельном подключении добавьте для него строку `RULE-SET`. Чтобы подключить новый доменный список на MikroTik, добавьте его путь в `ruleFiles` установленного скрипта. При локальной загрузке скопируйте на роутер и сам список.
- Каждый доменный файл должен содержать хотя бы одно правило и занимать меньше [63 КиБ](https://manual.mikrotik.com/docs/7.25/cli-reference/tool/fetch/). Чтобы подключить или исключить целый список на роутере, измените `ruleFiles` в установленном скрипте.
- Добавляйте `PROCESS-NAME` только в `surge/application.list`. Сохраняйте регистр. Для фиксированного пути к пакету используйте завершающий `/`, например `/Applications/Telegram.app/`. Если каталог меняется с версией, используйте шаблон полного пути, например `/opt/homebrew/Cellar/lima/*/bin/limactl` или `/*/Autodesk Fusion.app/*`. [Правила для процессов в Surge](https://manual.nssurge.com/rules/process.html)
