# Energygram — каталог источников расхода батареи

Документ ведётся в ветке `battery-optimizations`. Каждая находка: место в коде,
что именно тратит энергию, статус (исправлено / в работе / отложено / принято как есть),
волна фикса и коммит.

Легенда приоритета: **P1** — большой расход (фоновые wakeups, постоянные декодеры,
сетевые циклы), **P2** — заметный (частые таймеры на видимом экране, лишние рендеры),
**P3** — мелкий.

## Уже исправлено в Waves 1–3 (main, до этой ветки)

| # | Проблема | Фикс |
|---|----------|------|
| W1 | Idle wakeups и утечки сенсоров; магнитомер; файловое логирование; energy saving привязка к LPM/thermal | 19f4b9902c |
| W2 | DisplayLink VRR/ProMotion кеп 60 Гц при LPM/нагреве; DCT renderer на SharedDisplayLinkDriver; фоновые расширения 20с→5с | ad1b8c08ea |
| W3 | Переоткрытие кодеков при зацикливании GIF/видеостикеров; холостой 60 Гц спин GIF-сеток; фоновые таймеры стикеров | caeffc4565 |

## Wave 4 — исправлено в этой ветке

| # | Приоритет | Проблема | Место | Фикс / коммит |
|---|-----------|----------|-------|---------------|
| 4a-1 | P1 | Мини-апп с device_orientation утекал device-motion стрим (accel+gyro+magnetometer fusion) навсегда после закрытия веб-аппа — deinit останавливал accel/gyro, но не device motion | WebUI/Sources/WebAppController.swift | stopDeviceMotionUpdates в deinit — 45e1cad7fe |
| 4a-2 | P3 | ChatCameraOrientationSampler (10 Гц акселерометр) работал всё время жизни экрана камеры, включая редактор/галерею/коллаж, где камера уже остановлена | CameraScreen.swift | stop/start в pauseCameraCapture/resumeCameraCapture — 45e1cad7fe |
| 4b | P1 | AppLock: таймер 5с + атомарная запись LockState на диск каждые 5с всю foreground-сессию даже без пасскода (таймстамп нужен только для autolock, который без пасскода не сработает никогда) | AppLock/Sources/AppLock.swift:278 | shouldRun += accessChallengeData.data.isLockable — f917bd83f2 |
| 4c-1 | P1–2 | ChunkMediaPlayerV2 heartbeat 60 Гц при воспроизведении и 5 Гц вечно в idle (сторис/HLS видео) | MediaPlayer/ChunkMediaPlayerV2.swift | 20 Гц playing / 1 Гц idle (emitStatus сам троттлит до 10 Гц, backoff адаптивный) — 6475f1d09c |
| 4c-2 | P2 | MediaPlayerNode: на паузе repeat-таймер до 30 Гц перепроверял isReadyForMoreMediaData вечно (хуже всего для коротких зацикленных видео) | MediaPlayer/MediaPlayerNode.swift | не перевзводим таймер при timebase rate 0 — перезапуск через tick() — 6475f1d09c |
| 4c-3 | P2 | Зацикленные muted-видео (автоплей в чате, видеостикеры, кружки) продолжали декодиться всё время в фоне, пока у приложения есть background time (аудио, аплоады, VoIP-push) | MediaPlayer/MediaPlayer.swift | пауза muted-плееров на didEnterBackground, резюм на willEnterForeground, зеркалит visibility state machine — 6475f1d09c |
| 4d | P1–2 | SubcodecMultiAnimationRendererImpl: RunLoop-таймер 30/60 Гц жил пока любой спрайт "playing" — без учёта фона | SubcodecMultiAnimationRendererImpl.swift | инвалидация на фоне, пересоздание на foreground — 1e14645c9e |
| 4e-1 | P1 | DocumentPreviewController: 100 Гц рекурсивный обход всей иерархии view для скрытия chrome QuickLook всё время жизни превью документа | DocumentPreviewController.swift | 100→10 Гц — 0ec564a7f0 |
| 4e-2 | P2 | PeerInfoAvatarListNode: таймер 60 Гц для полоски прогресса видео-аватара + полный layout per tick | PeerInfoAvatarListNode.swift | 60→10 Гц — 0ec564a7f0 |
| 4e-3 | P2 | AdRemainingProgressComponent: таймер 0.25с НИКОГДА не инвалидировался — реальная утечка на каждый показ рекламы; тикал и после конца отсчёта | GalleryUI/AdRemainingProgressComponent.swift | таймер живёт только пока отсчёт активен + deinit — 0ec564a7f0 |
| 4e-4 | P2 | UniversalVideoGalleryItemOverlayNode: 0.5с ad-таймер переживал ноду, гоняя полный updateLayout | GalleryUI/UniversalVideoGalleryItem.swift | invalidate в deinit — 0ec564a7f0 |
| 4f | P1–2 | MetalVideoRenderingContext (звонки): display link 60 Гц всю жизнь звонка + MTLCommandBuffer аллокация на каждый тик даже без единого enabled view | TelegramCallsUI/MetalVideoRenderingView.swift | redraw раньше выходит без command buffer; link на паузе когда нет enabled views — b103d13b0e |
| 4g | P1 | Пауза voice/музыки держала AUGraph (converter→timePitch→mixer→EQ→RemoteIO) запущенным вечно: render callback ~94/с тишины, аудио-железо powered | MediaPlayer/MediaPlayer.swift | renderer.stop() через 5с паузы (проверенный путь session-loss), резюм через start() — 93106daba4 |
| 4h | P2 | Медиа-редактор: CADisplayLink 60/30fps тикал вечно, даже когда видео на паузе (body рано выходил, но wakeup каждый кадр) | MediaEditor/UniversalTextureSource.swift | isPaused при rate==0 && !forceUpdates — e1720299c7 |

## Найдено, решение принято: НЕ исправлять (с обоснованием)

| # | Проблема | Почему оставляем |
|---|----------|------------------|
| N1 | shortLog (critlog) пишет на диск без гейта: форматирование + write() syscall на каждое сетевое событие | Частота в реальности ~1/с в idle, стоимость ~50мкс на строку — это <0.1% CPU даже в пике. При этом critlog — единственная crash-diagnostic кольцевая запись, читается через Debug Settings. Потеря диагностики не стоит мизерной экономии |
| N2 | Chat-list preload во время background extensions (30 postbox views + prefetch медиа) | autodownloadInBackground=true — осознанная настройка пользователя (default true), фоновые расширения редки (обычные пуши обрабатывает Notification Service Extension, не основной процесс). Tradeoff реальный: прелод медиа = мгновенное открытие чатов |
| N3 | QoS транскрипции voice-сообщений .userInitiated | Транскрипция — user-initiated действие с видимой задержкой результата; .utility удвоил бы ожидание. Работа bounded и по запросу |
| N4 | Channel polling во время фона с открытым каналом | Инкрементальный опрос (только diff), дешёвый; польза сомнительна |
| N5 | ChatMessageVisibleThrottledProcessingManager 5с таймер | Пустой чат с нулём видимых сообщений — редкость; тик дешёвый (early-return на пустом set) |

## Найдено, в очереди на Wave 5+

| # | Приоритет | Проблема | Место |
|---|-----------|----------|-------|
| Q1 | P1 | AdaptedCallVideoSource: I420→NV12 CPU-конверсия каждого кадра + 2 CVMetalTexture на кадр даже когда ничего не отображается (экран звонка скрыт/PiP спрятан) | TelegramCallsUI/CallControllerNodeV2.swift:1063-1325 |
| Q2 | P1–2 | SampleBufferVideoRenderingView: CVPixelBufferCreate + full-frame CPU copy per frame без пула (нужен для PiP) | TelegramCallsUI/SampleBufferVideoRenderingView.swift:144-165 |
| Q3 | P2 | PiP продолжает decode+enqueue full-rate когда PiP-окно сдвинuto за край экрана (isPictureInPictureSuspended не учитывается) | PrivateCallScreen.swift:871, MediaStreamVideoComponent.swift:618-624 |
| Q4 | P2 | Metal video views рендерят в полном разрешении декодера, а не в размере view (сетка участников: 100pt тайл качает 1080p текстуры) | TelegramCallsUI/MetalVideoRenderingView.swift:376-381 |
| Q5 | P2 | Скринкаст: повторный GPU-downscale одного и того же кадра каждые 500мс на статичном экране; SCStreamConfiguration без width/height/queueDepth | ScreenCaptureKitScreencastSource.swift:360-364,570-577 |
| Q6 | P2–3 | GroupCallStreamPlayer: CIContext downscale каждого кадра + 15 Гц таймер даже без подписчиков; видеодекод не паузится когда только аудио | TelegramCallsUI/GroupCallStreamPlayer.swift:233-270 |
| Q7 | P2 | Локация-экраны: magnetometer heading + showsUserLocation на всё время жизни контроллера (не visibility) | LocationUI/LocationPickerControllerNode.swift:1080, LocationViewControllerNode.swift:830, LocationMapNode.swift:379 |
| Q8 | P3 | FaceScanScreen: capture session + Vision face detection ни разу не stopRunning пока экран жив | FaceScanScreen.swift:208 |
| Q9 | P2 | Веб-аппы: сенсоры продолжают стримить когда панель минимизирована | WebUI/Sources/WebAppController.swift |
| Q10 | P2–3 | BGContinuedProcessingTask loops: main-actor poll каждую 1с всю жизнь задачи | SharedWakeupManager.swift:619-691,797-877 |
| Q11 | P3 | keychainEntryForKey: синхронный cross-queue SQLCipher read на каждый connect/reconnect без кеша | Postbox.swift:5639-5643, Account.swift:24-52 |
| Q12 | P3 | DirectAnimatedStickerNode: ProcessInfo.isLowPowerModeEnabled/thermalState читаются per frame per sticker | DirectAnimatedStickerNode.swift:205-214 |
| Q13 | P3 | Premium screens: SceneKit рендерит 60fps постоянно (breathing star, shine) | PremiumStarComponent.swift:139-144, PremiumCoinComponent.swift:307 |
| Q14 | P2 | ScreenCaptureDetectionManager: 0.5с poll — всегда включён в DEBUG; в release при активной записи экрана крутится вечно в фоне | ScreenCaptureDetection.swift:137-158 |
| Q15 | P3 | 15+ countdown-текстовых таймеров (полл-голосования, mm:ss бейджи) — каждый свой таймер вместо shared seconds ticker | разные (см. отчёт агента) |
| Q16 | P2 | WidgetPublicDataPolling: до 5с интервал, не гейтован на foreground | State/WidgetPublicDataPolling.swift:21 |

## Wave 5 — второй раунд разведки (stories/keyboard/instantpage + fetch/upload/thumbnails)

(заполняется по мере поступления отчётов)
