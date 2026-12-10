workspace "Інформаційна система залучення та використання обладнання" "Модель C4 системи передавання списаного обладнання від компаній-донорів університету (ЛР № 8, Лісов І.О., ОІ-34)" {

    !impliedRelationships false

    model {
        // Особи - людські актори ЛР № 6 (зацікавлені сторони ST-01...ST-07 ЛР № 1)
        donor = person "Представник донора" "Пропонує партії обладнання, отримує рішення і звіти (ST-01)"
        coordinator = person "Координатор партнерств" "Ухвалює рішення, затверджує розподіл, оформлює акти (ST-02)"
        labHead = person "Завідувач лабораторії" "Реєструє потреби, підтверджує введення в експлуатацію (ST-03)"
        expert = person "Технічний експерт" "Перевіряє одиниці, фіксує статус MDM (ST-04)"
        accountant = person "Бухгалтер" "Оприбутковує обладнання, вносить інвентарні номери (ST-05)"
        logist = person "Логіст" "Організовує доставку обладнання (ST-06)"
        management = person "Керівництво університету" "Контролює стан передавань (ST-07)"
        admin = person "Адміністратор системи" "Керує обліковими записами й ролями"

        // Зовнішні системи - другорядні актори ЛР № 6 і адаптований клас ЛР № 7
        sed = softwareSystem "СЕД із сервісом КЕП" "Підписання актів приймання-передачі КЕП (DEP-02)" "Зовнішня система"
        delivery = softwareSystem "Служба доставки" "Заявки на доставку та статуси відправлень (DEP-03)" "Зовнішня система"
        mail = softwareSystem "Поштовий сервіс" "Поштовий сервер університету" "Зовнішня система"

        ets = softwareSystem "Система залучення та використання обладнання" "Пропозиції й потреби, технічна перевірка, розподіл, акти, доставка, облік і звіти донору" {
            !docs docs/architecture
            !adrs docs/adrs

            web = container "Веб-застосунок" "Інтерфейс усіх ролей: форми пропозицій, перевірки, опрацювання рішень, актів, доставки, обліку та звітів" "TypeScript, React (SPA)" "Браузер"

            api = container "API-сервер" "Логіка прецедентів UC-01...UC-16, автентифікація й авторизація запитів, журнал аудиту; модульний моноліт" "TypeScript, Node.js 22, NestJS" {

                group "Шар представлення" {
                    authGuard = component "Фільтр автентифікації й ролей" "Перевіряє JWT-токен і роль користувача, обмежує дані представника донора його компанією (FR-01, QR-03)" "NestJS Guard, Passport JWT"
                    proposalCtl = component "Контролер пропозицій" "REST-ресурси пропозицій партій, позицій і потреб лабораторій: подання, перевірка, імпорт з файлу (UC-02...UC-04)" "NestJS Controller"
                    decisionCtl = component "Контролер рішень" "REST-ресурси опрацювання пропозиції: дані опрацювання, рішення, коригування й затвердження розподілу (UC-08, UC-09)" "NestJS Controller"
                    operationsCtl = component "Контролер операцій" "REST-ресурси входу, потреб, перевірки, актів, доставки, обліку, звітів і облікових записів (UC-01, UC-05...UC-07, UC-10...UC-16)" "NestJS Controllers"
                }

                group "Шар застосунку й домену" {
                    proposalMgr = component "Керування пропозиціями" "Сценарій UC-02: перевірка позицій, створення партії з одиницями; реєстрація потреб лабораторій (UC-04)" "NestJS Provider, TypeScript"
                    decisionMgr = component "Керування рішеннями" "Сценарій UC-08: допустимі одиниці, рішення, проєкт і затвердження розподілу, сповіщення донора" "NestJS Provider, TypeScript"
                    rankingSvc = component "Сервіс ранжування" "Ранжований перелік потреб для допустимих одиниць; замінювана стратегія оцінки (UC-09, патерн Strategy)" "NestJS Provider, TypeScript"
                    inspectionSvc = component "Сервіс технічної перевірки" "Результати діагностики, категорія придатності, вартість відновлення, статус і виведення з MDM (UC-05...UC-07)" "NestJS Provider, TypeScript"
                    transferSvc = component "Сервіс передавання й доставки" "Акт приймання-передачі, пакет документів, заявки на доставку, оприбуткування й введення в експлуатацію (UC-10...UC-13)" "NestJS Provider, TypeScript"
                    reportSvc = component "Сервіс статусів і звітності" "Статуси партій і одиниць, квартальний звіт про використання для донора (UC-14, UC-15)" "NestJS Provider, TypeScript"
                    accountSvc = component "Сервіс облікових записів" "Вхід, видача JWT-токенів, облікові записи та ролі (UC-01, UC-16)" "NestJS Provider, bcrypt"
                }

                group "Шар інфраструктури" {
                    repos = component "Репозиторії MySQL" "Реалізують ІРепозиторійПартій, ІРепозиторійРішень, ІРепозиторійПотреб і репозиторії решти модулів; записують журнал аудиту в одній транзакції (патерн Repository, QR-04)" "TypeORM, mysql2"
                    notifyAdapter = component "Адаптер сповіщень" "Реалізує ІСповіщенняДонора: ставить у чергу завдання надіслати лист донору (патерн Adapter)" "BullMQ (producer)"
                    integrationAdapter = component "Адаптер інтеграцій" "Реалізує ІПідписанняАктів та ІДоставка: ставить у чергу завдання для СЕД і служби доставки (патерн Adapter, QR-09)" "BullMQ (producer)"
                }
            }

            db = container "База даних equipment_transfer" "17 таблиць ЛР № 4: користувачі й ролі, партії й одиниці, перевірки, потреби, рішення й розподіл, акти, відправлення, журнал аудиту" "MySQL 8.0, InnoDB" "База даних"

            queue = container "Черга завдань" "Завдання інтеграцій і сповіщень, що очікують виконання або повтору" "Redis 7, BullMQ" "Черга"

            worker = container "Обробник інтеграцій" "Виконує завдання з черги: передає акти до СЕД, створює заявки на доставку, надсилає листи; повторює невдалі запити, опитує статуси" "TypeScript, Node.js 22, NestJS (фоновий процес)"
        }

        // Рівень 1 - системний контекст (без технологій)
        donor -> ets "Подає пропозиції партій, переглядає статуси та звіти про використання" {
            properties {
                "structurizr.inspection.model.relationship.technology" "ignore"
            }
        }
        coordinator -> ets "Ухвалює рішення щодо пропозицій, затверджує розподіл, оформлює акти" {
            properties {
                "structurizr.inspection.model.relationship.technology" "ignore"
            }
        }
        labHead -> ets "Реєструє потреби, підтверджує введення в експлуатацію" {
            properties {
                "structurizr.inspection.model.relationship.technology" "ignore"
            }
        }
        expert -> ets "Фіксує результати перевірки та статус MDM" {
            properties {
                "structurizr.inspection.model.relationship.technology" "ignore"
            }
        }
        accountant -> ets "Отримує пакет документів, вносить інвентарні номери" {
            properties {
                "structurizr.inspection.model.relationship.technology" "ignore"
            }
        }
        logist -> ets "Створює заявки на доставку" {
            properties {
                "structurizr.inspection.model.relationship.technology" "ignore"
            }
        }
        management -> ets "Переглядає стан передавань" {
            properties {
                "structurizr.inspection.model.relationship.technology" "ignore"
            }
        }
        admin -> ets "Керує обліковими записами та ролями" {
            properties {
                "structurizr.inspection.model.relationship.technology" "ignore"
            }
        }
        ets -> sed "Передає акти на підписання КЕП, отримує статус підписання" {
            properties {
                "structurizr.inspection.model.relationship.technology" "ignore"
            }
        }
        ets -> delivery "Створює заявки на доставку, отримує статуси відправлень" {
            properties {
                "structurizr.inspection.model.relationship.technology" "ignore"
            }
        }
        ets -> mail "Надсилає листи з рішеннями щодо пропозицій" {
            properties {
                "structurizr.inspection.model.relationship.technology" "ignore"
            }
        }
        mail -> donor "Доставляє рішення щодо пропозицій" {
            properties {
                "structurizr.inspection.model.relationship.technology" "ignore"
            }
        }

        // Рівень 2 - контейнери
        donor -> web "Подає пропозиції, переглядає статуси й звіти" "HTTPS"
        coordinator -> web "Опрацьовує пропозиції, оформлює акти" "HTTPS"
        labHead -> web "Реєструє потреби, підтверджує введення" "HTTPS"
        expert -> web "Вносить результати перевірки" "HTTPS"
        accountant -> web "Отримує документи, вносить інвентарні номери" "HTTPS"
        logist -> web "Вносить дані відправлень" "HTTPS"
        management -> web "Переглядає стан передавань" "HTTPS"
        admin -> web "Керує обліковими записами" "HTTPS"
        web -> api "Викликає REST API з JWT-токеном" "JSON/HTTPS"
        api -> db "Читає й записує дані та журнал аудиту" "SQL/TCP"
        api -> queue "Ставить завдання інтеграцій і сповіщень" "Redis, BullMQ" "Асинхронний"
        worker -> queue "Отримує завдання, планує повтори" "Redis, BullMQ" "Асинхронний"
        worker -> db "Оновлює статуси актів, відправлень і сповіщень" "SQL/TCP"
        worker -> sed "Передає акти, запитує статус підписання" "JSON/HTTPS (REST)"
        worker -> delivery "Створює заявки, запитує статуси відправлень" "JSON/HTTPS (REST)"
        worker -> mail "Надсилає листи донорам" "SMTP/STARTTLS"

        // Рівень 3 - компоненти API-сервера
        web -> authGuard "Надсилає запити з JWT-токеном" "JSON/HTTPS"
        authGuard -> proposalCtl "Передає запит донора чи завідувача лабораторії" "NestJS DI"
        authGuard -> decisionCtl "Передає запит координатора" "NestJS DI"
        authGuard -> operationsCtl "Передає запит відповідно до ролі" "NestJS DI"
        proposalCtl -> proposalMgr "Передає позиції партії й потреби" "NestJS DI"
        decisionCtl -> decisionMgr "Передає рішення й коригування розподілу" "NestJS DI"
        operationsCtl -> inspectionSvc "Передає результати перевірки" "NestJS DI"
        operationsCtl -> transferSvc "Передає дії з актами, доставкою й обліком" "NestJS DI"
        operationsCtl -> reportSvc "Запитує статуси й звіти" "NestJS DI"
        operationsCtl -> accountSvc "Передає облікові дані й зміни ролей" "NestJS DI"
        decisionMgr -> rankingSvc "Запитує ранжований перелік потреб (UC-09)" "NestJS DI"
        proposalMgr -> repos "Перевіряє серійні номери, зберігає партії й потреби" "Інтерфейс-порт, NestJS DI"
        decisionMgr -> repos "Читає партію, зберігає рішення й розподіл" "Інтерфейс-порт, NestJS DI"
        rankingSvc -> repos "Читає незадоволені потреби" "Інтерфейс-порт, NestJS DI"
        inspectionSvc -> repos "Зберігає перевірки, читає довідник вартості" "Інтерфейс-порт, NestJS DI"
        transferSvc -> repos "Зберігає акти, відправлення, інвентарні номери" "Інтерфейс-порт, NestJS DI"
        reportSvc -> repos "Читає статуси та дані використання" "Інтерфейс-порт, NestJS DI"
        accountSvc -> repos "Читає й зберігає облікові записи" "Інтерфейс-порт, NestJS DI"
        decisionMgr -> notifyAdapter "Передає рішення для сповіщення донора" "Інтерфейс-порт, NestJS DI" "Асинхронний"
        transferSvc -> integrationAdapter "Передає акт на підписання, заявку на доставку" "Інтерфейс-порт, NestJS DI" "Асинхронний"
        repos -> db "Читає й записує дані та журнал аудиту" "SQL/TCP"
        notifyAdapter -> queue "Ставить завдання «надіслати лист»" "Redis, BullMQ" "Асинхронний"
        integrationAdapter -> queue "Ставить завдання для СЕД і служби доставки" "Redis, BullMQ" "Асинхронний"

        // Розгортання
        prod = deploymentEnvironment "Production" {
            deploymentNode "Пристрій користувача" "Робоче місце користувача будь-якої ролі" "ПК або ноутбук, веб-браузер" {
                webInst = containerInstance web
            }
            deploymentNode "Дата-центр університету" "Серверна інфраструктура університету (CON-03)" "Мережа кампусу, міжмережевий екран" {
                deploymentNode "Сервер застосунків" "Віртуальна машина: 4 vCPU, 8 ГБ RAM" "Ubuntu Server 24.04 LTS" {
                    deploymentNode "Docker Engine" "Контейнери з політикою перезапуску й перевірками стану" "Docker Engine 27, Docker Compose" {
                        proxy = infrastructureNode "Зворотний проксі" "Завершує TLS 1.2+, роздає статичні файли SPA, маршрутизує /api" "nginx 1.26"
                        apiInst = containerInstance api
                        workerInst = containerInstance worker
                        queueInst = containerInstance queue
                    }
                }
                deploymentNode "Сервер бази даних" "Віртуальна машина: 4 vCPU, 16 ГБ RAM, щоденне резервне копіювання" "Ubuntu Server 24.04 LTS" {
                    deploymentNode "СКБД" "Схема equipment_transfer (ЛР № 4)" "MySQL 8.0 Community Server" {
                        dbInst = containerInstance db
                    }
                }
            }
            deploymentNode "Зовнішні сервіси" "Системи поза межами університетської мережі" "Інтернет" {
                sedInst = softwareSystemInstance sed
                deliveryInst = softwareSystemInstance delivery
                mailInst = softwareSystemInstance mail
            }
            webInst -> proxy "Завантажує SPA, надсилає запити до API" "HTTPS, порт 443"
            proxy -> apiInst "Передає запити до API" "HTTP, порт 3000"
        }
    }

    views {
        systemContext ets "Context" "Діаграма системного контексту" {
            include *
        }

        container ets "Containers" "Діаграма контейнерів" {
            include *
            // зв'язок показано на діаграмі контексту
            exclude relationship==mail->donor
        }

        component api "Components" "Діаграма компонентів контейнера API-сервер" {
            include *
        }

        dynamic ets "UC08" "Динамічна діаграма UC-08 «Опрацювати пропозицію партії»" {
            coordinator -> web "Відкриває перевірену партію"
            web -> api "Запитує дані опрацювання партії"
            api -> db "Читає партію, результати перевірки й незадоволені потреби"
            coordinator -> web "Ухвалює рішення, перевіряє й затверджує розподіл"
            web -> api "Надсилає рішення й затверджений розподіл"
            api -> db "Зберігає рішення, розподіл, статуси одиниць і журнал аудиту"
            api -> queue "Ставить завдання «надіслати рішення донору»"
            worker -> queue "Отримує завдання"
            worker -> mail "Надсилає лист із рішенням"
            worker -> db "Позначає донора повідомленим"
            mail -> donor "Доставляє рішення щодо пропозиції"
            autoLayout lr 200 150
        }

        deployment ets prod "Deployment" "Діаграма розгортання, середовище Production" {
            include *
            // запити браузера проходять через зворотний проксі
            exclude relationship==webInst->apiInst
        }

        terminology {
            person "Особа"
            softwareSystem "Програмна система"
            container "Контейнер"
            component "Компонент"
            deploymentNode "Вузол розгортання"
            infrastructureNode "Інфраструктурний вузол"
            relationship "Зв'язок"
        }

        styles {
            element "Element" {
                color #ffffff
            }
            element "Person" {
                shape Person
                background #08427b
                width 400
                height 400
            }
            element "Software System" {
                background #1168bd
            }
            element "Зовнішня система" {
                background #8b8b8b
            }
            element "Container" {
                background #438dd5
            }
            element "Браузер" {
                shape WebBrowser
            }
            element "База даних" {
                shape Cylinder
            }
            element "Черга" {
                shape Pipe
            }
            element "Component" {
                background #85bbf0
                color #000000
            }
            element "Infrastructure Node" {
                background #ffffff
                color #000000
                stroke #444444
                strokeWidth 3
            }
            element "Deployment Node" {
                color #000000
            }
            element "Group" {
                color #444444
            }
            relationship "Relationship" {
                style dashed
                width 320
            }
            relationship "Асинхронний" {
                style dotted
                thickness 4
            }
        }
    }

    configuration {
        scope softwaresystem
    }

}
