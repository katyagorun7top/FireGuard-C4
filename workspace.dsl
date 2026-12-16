workspace "FireGuard" "Модель C4 системи раннього виявлення лісових пожеж (ЛР № 8, Горун К., ОІ-32)" {

    !impliedRelationships false

    model {
        // Особи – актори ЛР № 6
        dispatcher = person "Диспетчер" "Працівник моніторингового центру: опрацьовує сповіщення й призначає польові перевірки"
        forester = person "Лісник-інспектор" "Перевіряє сповіщення на місці й вносить результат перевірки"
        manager = person "Керівник управління" "Аналізує звіти про сповіщення й підтверджені пожежі"
        admin = person "Адміністратор" "Фахівець ІТ-служби: керує обліковими записами й графіками чергувань"

        // Зовнішні системи – ES-01…ES-05 (ЛР № 1), актори-системи ЛР № 6
        firms = softwareSystem "NASA FIRMS" "Дані про теплові аномалії з супутників MODIS і VIIRS" "External"
        meteo = softwareSystem "Метеосервіс регіону" "Показники метеостанцій регіону" "External"
        gis = softwareSystem "ГІС-шар лісового кадастру" "Межі лісових ділянок (кварталів і виділів)" "External"
        gateway = softwareSystem "SMS/push-шлюз" "Доставляє push-сповіщення та SMS на мобільні пристрої" "External"
        dsns = softwareSystem "ІС ДСНС" "Система оперативного реагування ДСНС" "External"

        fireguard = softwareSystem "FireGuard" "Раннє виявлення лісових пожеж: сповіщення про теплові аномалії з пріоритетом, польові перевірки, ескалація до ДСНС і звіти" {
            web = container "Веб-застосунок" "Список і карта сповіщень, призначення перевірок, звіти, облікові записи" "TypeScript, React, Leaflet" "Browser"
            mobile = container "Мобільний застосунок лісника" "Призначені сповіщення, результат перевірки з фото; черга передачі без зв'язку" "TypeScript, React Native" "Mobile"
            api = container "API-сервер" "Логіка прецедентів користувачів: сповіщення, перевірки, статуси, звіти, автентифікація й ролі" "Java 21, Spring Boot 3" {
                group "Шар представлення" {
                    secFilter = component "Фільтр безпеки" "Перевіряє токен доступу й роль користувача для кожного запиту (усі запити, UC-01)" "Spring Security, JWT"
                    accountCtl = component "Контролер облікових записів" "Вхід, видача токенів, облікові записи й графіки чергувань (UC-01, UC-12)" "Spring MVC, REST"
                    alertCtl = component "Контролер сповіщень" "Перелік за пріоритетом, дані карти, рішення диспетчера (UC-03, UC-04, UC-06, UC-08)" "Spring MVC, REST"
                    checkCtl = component "Контролер польових перевірок" "Запити форм призначення (веб) і результату перевірки (мобільний) (UC-05, UC-07)" "Spring MVC, REST"
                    reportCtl = component "Контролер звітів" "Запити звіту за період і територію (UC-11)" "Spring MVC, REST"
                }
                group "Шар застосунку й домену" {
                    accountSvc = component "Сервіс облікових записів" "Автентифікація, ролі, облікові записи, чергування (UC-01, UC-12)" "Java-модуль"
                    alertSvc = component "Сервіс сповіщень" "Упорядкування за пріоритетом, вибірка для карти, закриття сповіщень (UC-03, UC-04, UC-06, UC-08)" "Java-модуль"
                    checkMgr = component "Керування перевірками" "Підбір чергових лісників, призначення, результат перевірки, обробка недоставки (UC-05, UC-07)" "Java-модуль"
                    statusSvc = component "Сервіс статусів" "Перевіряє дозволений перехід і записує зміну в історію (UC-09)" "Java-модуль"
                    reportSvc = component "Сервіс звітності" "Агрегує сповіщення й підтверджені пожежі за період і територію (UC-11)" "Java-модуль"
                }
                group "Шар інфраструктури (адаптери)" {
                    repos = component "Репозиторії MySQL" "Реалізують порти ІРепозиторій…; патерн Repository (UC-01, UC-03…UC-09, UC-11, UC-12)" "Spring Data JDBC"
                    smsAdapter = component "Адаптер SMS/push-шлюзу" "Реалізує ІСповіщенняЛісника: надсилання, звіти про доставку, повтор; патерн Adapter (UC-05)" "Spring WebClient"
                    eventChannel = component "Канал подій диспетчера" "Реалізує ІСповіщенняДиспетчера: події в браузер диспетчера; патерн Adapter (UC-05, UC-07)" "Spring SseEmitter"
                    photoStore = component "Адаптер сховища фото" "Реалізує ІСховищеФото: зберігає фото й повертає URL; патерн Adapter (UC-07)" "Java NIO"
                }
            }
            worker = container "Обробник даних моніторингу" "За розкладом отримує аномалії й метеодані, формує сповіщення з пріоритетом, ескалює до ДСНС" "Java 21, Spring Boot 3, планувальник"
            db = container "База даних fireguard" "14 таблиць ЛР № 4: аномалії, метеодані, ділянки, сповіщення, перевірки, історія, користувачі" "MySQL 8.4" "Database"
            photos = container "Сховище фото перевірок" "Файли фотофіксації польових перевірок; посилання – field_check.photo_url" "Файлова система (том Docker)" "FileStore"
        }

        // Рівень 1 – системний контекст (без технологій)
        dispatcher -> fireguard "Опрацьовує сповіщення й призначає польові перевірки"
        forester -> fireguard "Вносить результати польових перевірок"
        manager -> fireguard "Отримує звіти про сповіщення й пожежі"
        admin -> fireguard "Керує обліковими записами й графіками чергувань"
        fireguard -> firms "Отримує теплові аномалії"
        fireguard -> meteo "Отримує метеопоказники"
        fireguard -> gis "Отримує межі лісових ділянок"
        fireguard -> gateway "Надсилає повідомлення лісникам і адміністратору"
        fireguard -> dsns "Передає ескальовані сповіщення"
        gateway -> forester "Доставляє push/SMS про призначення"
        gateway -> admin "Доставляє SMS про втрату зв'язку з NASA FIRMS"

        // Рівень 2 – контейнери
        dispatcher -> web "Переглядає сповіщення, призначає перевірки"
        manager -> web "Формує звіти"
        admin -> web "Керує обліковими записами й чергуваннями"
        forester -> mobile "Переглядає призначення, вносить результат"
        web -> api "Викликає API з токеном доступу" "JSON/HTTPS"
        api -> web "Надсилає події диспетчеру" "SSE/HTTPS" "Async"
        mobile -> api "Отримує призначення, передає результати й фото" "JSON/HTTPS"
        api -> db "Читає й записує дані" "SQL/TCP (JDBC)"
        api -> photos "Зберігає й читає фото" "Файловий ввід-вивід"
        api -> gateway "Надсилає призначення лісникові" "JSON/HTTPS" "Async"
        gateway -> api "Надсилає звіти про доставку" "JSON/HTTPS (webhook)" "Async"
        worker -> firms "Отримує нові аномалії кожні 10 хв" "REST/HTTPS (CSV)"
        worker -> meteo "Отримує метеопоказники щогодини" "REST/HTTPS (JSON)"
        worker -> gis "Оновлює межі ділянок щодоби" "HTTPS (GeoJSON)"
        worker -> db "Записує аномалії, метеодані, сповіщення" "SQL/TCP (JDBC)"
        worker -> dsns "Передає ескальовані сповіщення" "JSON/HTTPS"
        worker -> gateway "Надсилає SMS адміністратору" "JSON/HTTPS" "Async"

        // Рівень 3 – компоненти API-сервера
        web -> secFilter "Надсилає запити з токеном" "JSON/HTTPS"
        mobile -> secFilter "Надсилає запити з токеном" "JSON/HTTPS"
        secFilter -> accountCtl "Передає запити входу й адміністрування"
        secFilter -> alertCtl "Передає запити диспетчера"
        secFilter -> checkCtl "Передає запити перевірок"
        secFilter -> reportCtl "Передає запити керівника"
        accountCtl -> accountSvc "Автентифікує, змінює облікові записи"
        alertCtl -> alertSvc "Отримує й закриває сповіщення"
        checkCtl -> checkMgr "Призначає перевірку, вносить результат"
        reportCtl -> reportSvc "Формує звіт"
        alertSvc -> statusSvc "Змінює статус (UC-09)"
        checkMgr -> statusSvc "Змінює статус (UC-09)"
        accountSvc -> repos "Читає й зберігає облікові записи"
        alertSvc -> repos "Читає й зберігає сповіщення"
        checkMgr -> repos "Читає сповіщення й лісників, зберігає перевірки"
        reportSvc -> repos "Читає дані для звіту"
        checkMgr -> smsAdapter "Надсилає призначення" "" "Async"
        smsAdapter -> checkMgr "Повідомляє про недоставку" "" "Async"
        checkMgr -> eventChannel "Повідомляє про результат і затримку" "" "Async"
        checkMgr -> photoStore "Зберігає фото"
        repos -> db "Читає й записує дані" "SQL/TCP (JDBC)"
        photoStore -> photos "Записує й читає файли" "Файловий ввід-вивід"
        smsAdapter -> gateway "Надсилає повідомлення" "JSON/HTTPS" "Async"
        gateway -> smsAdapter "Надсилає звіти про доставку" "JSON/HTTPS (webhook)" "Async"
        eventChannel -> web "Надсилає події" "SSE/HTTPS" "Async"

        // Розгортання
        production = deploymentEnvironment "Production" {
            deploymentNode "Робоча станція користувача" "" "ПК; Chrome / Firefox / Edge" {
                webInst = containerInstance web
            }
            deploymentNode "Смартфон лісника-інспектора" "" "Android / iOS" {
                mobileInst = containerInstance mobile
            }
            deploymentNode "Серверна ІТ-служби управління" "" "Локальна мережа управління" {
                deploymentNode "Сервер DMZ" "" "Ubuntu Server 24.04 LTS" {
                    proxy = infrastructureNode "Зворотний проксі" "TLS, статичні файли SPA, маршрутизація /api і /webhook" "nginx 1.26"
                }
                deploymentNode "Сервер застосунків" "" "Ubuntu Server 24.04 LTS, Docker Engine" {
                    apiInst = containerInstance api
                    workerInst = containerInstance worker
                    photosInst = containerInstance photos
                }
                deploymentNode "Сервер бази даних" "" "Ubuntu Server 24.04 LTS" {
                    deploymentNode "СКБД" "" "MySQL 8.4 LTS Community Server" {
                        dbInst = containerInstance db
                    }
                }
            }
        }

        webInst -> proxy "Завантажує SPA, надсилає запити, отримує події" "HTTPS, порт 443"
        mobileInst -> proxy "Надсилає запити до API" "HTTPS, порт 443"
        proxy -> apiInst "Передає запити до API" "HTTP, порт 8080"
    }

    views {
        systemContext fireguard "Context" "Діаграма системного контексту FireGuard" {
            include *
            autoLayout lr
        }

        container fireguard "Containers" "Діаграма контейнерів FireGuard" {
            include *
            // доставку повідомлень особам показано на діаграмі контексту
            exclude relationship==gateway->forester
            exclude relationship==gateway->admin
            autoLayout tb
        }

        component api "Components" "Діаграма компонентів контейнера API-сервер" {
            include *
            autoLayout tb
        }

        dynamic fireguard "UC05" "Динамічна діаграма UC-05 «Призначити польову перевірку»" {
            dispatcher -> web "Обирає сповіщення й ініціює призначення"
            web -> api "Запитує лісників на чергуванні"
            api -> db "Читає сповіщення, ділянку й графік чергувань"
            dispatcher -> web "Обирає лісника"
            web -> api "Надсилає призначення"
            api -> db "Зберігає перевірку, статус «Призначено» й запис історії"
            api -> gateway "Надсилає повідомлення про призначення"
            gateway -> forester "Доставляє push/SMS із координатами"
            gateway -> api "Надсилає звіт про доставку"
            autoLayout lr
        }

        deployment fireguard production "Deployment" "Діаграма розгортання, середовище Production" {
            include *
            // запити клієнтів проходять через зворотний проксі
            exclude relationship==webInst->apiInst
            exclude relationship==mobileInst->apiInst
            exclude relationship==apiInst->webInst
            autoLayout lr
        }

        styles {
            element "Element" {
                color #ffffff
            }

            element "Person" {
                shape Person
                background #08427b
            }

            element "Software System" {
                background #438dd5
            }

            element "External" {
                background #8b8b8b
            }

            element "Container" {
                background #438dd5
            }

            element "Browser" {
                shape WebBrowser
            }

            element "Mobile" {
                shape MobileDevicePortrait
            }

            element "Database" {
                shape Cylinder
            }

            element "FileStore" {
                shape Folder
            }

            element "Component" {
                background #b7d6f4
                color #000000
            }

            element "Infrastructure Node" {
                background #e5e5e5
                color #000000
            }

            relationship "Relationship" {
                style dashed
            }

            relationship "Async" {
                style dotted
            }
        }
    }
}
