import Foundation

extension AppLanguage {
    // Newline-delimited UTF-8 localization tables (one key list and one value block per language).
    static let strings: [String: [String: String]] = {
        let keys = rawKeys.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        var result: [String: [String: String]] = [:]
        result.reserveCapacity(rawTables.count)
        for (code, block) in rawTables {
            let values = block.split(separator: "\n", omittingEmptySubsequences: false)
            var table: [String: String] = [:]
            table.reserveCapacity(keys.count + (code == "en" ? englishOnlyStrings.count : 0))
            for (key, value) in zip(keys, values) {
                table[key] = String(value)
            }
            if code == "en" {
                for (key, value) in englishOnlyStrings {
                    table[key] = value
                }
            }
            result[code] = table
        }
        return result
    }()

    // English-only technical/backend errors (AppLanguage.t falls back to "en" automatically).
    private static let englishOnlyStrings: [String: String] = [
        "direct.noInterface": "No active network connection",
        "devices.errorTitle": "Could not load devices",
        "update.checkFailedTitle": "Update check failed",
        "alert.openFailed": "Could not open {name}",
        "alert.checkTailscale": "Check that both devices are connected to Tailscale.",
        "ai.directFailed": "Direct network couldn’t start on this port.",
        "ai.tailscaleFailed": "Tailscale connection hit an unexpected issue.",
        "tailscale.tunRequired": "Tailscale requires TUN mode (userspace unsupported).",
        "ai.updateFailed": "Couldn’t complete the update.",
    ]

    private static let rawKeys = """
    menu.local
    menu.connected
    menu.looking
    menu.noPeers
    menu.controlling
    menu.unavailable
    menu.open
    menu.connectTailscale
    menu.checkUpdates
    menu.updateAvailable
    menu.quit
    status.connected
    status.ready
    status.setupNeeded
    status.offline
    perm.title
    perm.screenName
    perm.screenDesc
    perm.accessibilityName
    perm.accessibilityDesc
    perm.grant
    perm.granted
    share.title
    share.scanOrCopy
    share.connecting
    share.copied
    share.copyLink
    tailscale.httpsRequired
    tailscale.openConsole
    direct.title
    direct.active
    direct.inactive
    direct.rotateHelp
    direct.portTooltip
    direct.portTitle
    direct.portApply
    direct.portHint
    direct.portInvalid
    devices.title
    devices.looking
    devices.emptyTitle
    devices.emptySub
    devices.controlling
    devices.online
    devices.offline
    devices.connect
    devices.connected
    devices.show
    footer.remoteUnlock
    footer.remoteUnlockHelp
    footer.launchAtLogin
    update.downloading
    update.verifying
    update.installing
    update.upToDateTitle
    update.upToDateBody
    update.ok
    ai.copy
    ai.copied
    devices.wake
    devices.wakeSentVia
    devices.wakeNoRelay
    devices.wakeFailed
    time.justNow
    time.minAgo
    time.hourAgo
    time.dayAgo
    settings.title
    settings.mac
    settings.viewer
    settings.general
    settings.browser
    settings.cancel
    browser.open
    browser.system
    browser.missing
    browser.reuse
    browser.detail
    browser.failed
    unlock.installed
    unlock.absent
    unlock.pending
    unlock.unavailable
    unlock.install
    unlock.remove
    unlock.approve
    unlock.detail
    unlock.removeDetail
    unlock.notFound
    hub.share
    hub.you
    hub.direct
    hub.refresh
    hub.enabled
    hub.disabled
    hub.pending
    hub.unknown
    hub.enabledHelp
    hub.disabledHelp
    hub.pendingHelp
    hub.unknownHelp
    settings.appearance
    settings.system
    settings.light
    settings.dark
    hub.localUnlock
    """

    private static let rawTables: [(String, String)] = [
        ("en", """
        Deep Remote Viewer · Local
        Deep Remote Viewer · {count} connected
        Looking for desktops…
        No other Deep Remote Viewer desktops online
        {name} · Controlling this Mac
        {name} · Unavailable
        Open Deep Remote Viewer…
        Connect to Tailscale
        Check for Updates…
        Update Available (v{version})…
        Quit Deep Remote Viewer
        {count} connected
        Ready
        Setup needed
        Offline
        macOS permissions needed
        Screen Recording
        View this Mac’s screen
        Accessibility
        Control mouse and keyboard
        Grant
        Granted
        Share This Mac
        Scan with your phone, or copy the link
        Connecting to Tailscale…
        Copied
        Copy Link
        Enable HTTPS Certificates in Tailscale Admin
        Open Console
        Direct Network
        All interfaces active · choose an address to share
        Also allow Wi-Fi, EasyTier, NetBird, or WireGuard
        Reset access token and sign out existing browsers
        Click to change port
        Direct Network Port
        Apply
        1024-65535 (excluding {servePorts} and {controlPorts})
        Enter a port between 1024 and 65535 (not {servePorts} or {controlPorts}).
        My Devices
        Looking for your other Macs…
        No other devices yet
        Open Deep Remote Viewer on another device, or share this Mac to connect from your phone.
        Controlling this Mac
        Online
        Offline
        Connect
        Connected
        Show
        Remote unlock
        Allow typing your password remotely on the macOS Lock Screen
        Launch at login
        Downloading v{version}… {pct}%
        Verifying update…
        Installing & restarting…
        You’re up to date
        Deep Remote Viewer {version} is currently the newest version available.
        OK
        Copy for AI
        Copied · Paste to AI
        Wake
        Wake packet sent via {host}
        No LAN relay
        Wake failed
        just now
        {n}m ago
        {n}h ago
        {n}d ago
        Settings
        This Mac
        Viewer
        General
        Browser
        Cancel
        Open in
        System Default
        Browser unavailable
        Reuse an existing viewer window
        Applies to all devices on this Mac. Reuse requires Accessibility access and a matching window in the selected browser.
        Choose an available browser in Settings and try again.
        Service installed
        Service not installed
        Approval required
        Service unavailable
        Install Service
        Remove Service
        Open Login Items
        Install a privileged background service on this Mac to enter your password remotely at the lock screen. Administrator approval is required.
        Removing the service stops remote password entry at the lock screen on this Mac.
        Service not found
        Share {name}
        {name} (you)
        Direct
        Refresh devices
        On
        Off
        Approval required
        Unknown
        The remote Mac reports its service is enabled. You still need your password at the lock screen.
        The service is off. Install it in Remote Unlock settings on the remote Mac.
        Approve the service in Login Items on the remote Mac.
        No current status is available. Older versions don’t report Remote Unlock.
        Appearance
        System
        Light
        Dark
        Remote Unlock on this Mac
        """),
        ("zh-Hans", """
        Deep Remote Viewer · 仅本地
        Deep Remote Viewer · {count} 个已连接
        正在查找设备…
        暂无其他在线 Deep Remote Viewer 设备
        {name} · 正在控制此 Mac
        {name} · 不可用
        打开 Deep Remote Viewer…
        连接 Tailscale
        检查更新…
        发现新版本 (v{version})…
        退出 Deep Remote Viewer
        {count} 个已连接
        就绪
        待授权
        离线
        需要 macOS 权限
        屏幕录制
        查看此 Mac 的屏幕画面
        辅助功能
        远程控制鼠标与键盘
        去授权
        已授权
        共享此 Mac
        用手机扫码，或复制链接
        正在连接 Tailscale…
        已复制
        复制链接
        请在 Tailscale 控制台开启 HTTPS 证书
        打开控制台
        直连网络
        所有网卡已启用 · 选择要分享的地址
        同时支持 Wi-Fi、EasyTier、NetBird 或 WireGuard
        重置访问令牌并注销已登录的浏览器
        点击修改端口
        直连网络端口
        应用
        1024-65535（不含 {servePorts} 与 {controlPorts}）
        请输入 1024 至 65535 之间的端口（不能为 {servePorts} 或 {controlPorts}）。
        我的设备
        正在查找其他设备…
        暂无其他设备
        在其他设备打开 Deep Remote Viewer，或共享这台 Mac 以便从手机连接。
        正在控制此 Mac
        在线
        离线
        连接
        已连接
        切换
        远程解锁
        允许在 macOS 锁屏界面远程输入密码
        开机自启
        正在下载 v{version}… {pct}%
        正在校验安装包…
        正在安装并重启…
        已是最新版本
        Deep Remote Viewer {version} 已是当前最新版本。
        好
        复制给 AI 排错
        已复制 · 粘贴给 AI
        唤醒
        已通过 {host} 发送唤醒包
        无同网段中继
        唤醒失败
        刚刚
        {n} 分钟前
        {n} 小时前
        {n} 天前
        设置
        这台 Mac
        查看器
        通用
        浏览器
        取消
        打开方式
        系统默认
        浏览器不可用
        复用现有查看器窗口
        适用于这台 Mac 上的所有设备。复用窗口需要辅助功能权限和所选浏览器中的匹配窗口。
        请在设置中选择可用的浏览器后重试。
        服务已安装
        服务未安装
        需要批准
        服务不可用
        安装服务
        移除服务
        打开登录项
        在这台 Mac 上安装具有特权的后台服务，以便在锁定屏幕上远程输入密码。需要管理员批准。
        移除服务后，将无法在这台 Mac 的锁定屏幕上远程输入密码。
        未找到服务
        共享 {name}
        {name}（本机）
        直连
        刷新设备
        已开启
        已关闭
        需要批准
        未知
        远程 Mac 的服务已启用。仍需在锁定屏幕输入密码。
        服务已关闭。请在远程 Mac 的远程解锁设置中安装。
        请在远程 Mac 的登录项中批准该服务。
        暂无状态。旧版本不报告远程解锁状态。
        外观
        跟随系统
        浅色
        深色
        此 Mac 的远程解锁
        """),
        ("zh-Hant", """
        Deep Remote Viewer · 僅本機
        Deep Remote Viewer · {count} 個已連線
        正在搜尋裝置…
        目前無其他線上 Deep Remote Viewer 裝置
        {name} · 正在控制此 Mac
        {name} · 無法使用
        開啟 Deep Remote Viewer…
        連線至 Tailscale
        檢查更新…
        有新版本可用 (v{version})…
        結束 Deep Remote Viewer
        {count} 個已連線
        就緒
        待授權
        離線
        需要 macOS 權限
        螢幕錄製
        檢視此 Mac 的螢幕畫面
        輔助使用
        遠端控制滑鼠與鍵盤
        前往授權
        已授權
        分享此 Mac
        用手機掃碼，或複製連結
        正在連線至 Tailscale…
        已複製
        複製連結
        請在 Tailscale 控制台開啟 HTTPS 憑證
        開啟控制台
        直連網路
        所有介面已啟用 · 選擇要分享的位址
        同時支援 Wi-Fi、EasyTier、NetBird 或 WireGuard
        重設存取權杖並登出現有瀏覽器
        點擊變更連接埠
        直連網路連接埠
        套用
        1024-65535（不含 {servePorts} 與 {controlPorts}）
        請輸入 1024 至 65535 之間的連接埠（不可為 {servePorts} 或 {controlPorts}）。
        我的裝置
        正在搜尋其他裝置…
        尚無其他裝置
        在其他裝置開啟 Deep Remote Viewer，或共享這台 Mac 以便從手機連線。
        正在控制此 Mac
        線上
        離線
        連線
        已連線
        切換
        遠端解鎖
        允許在 macOS 鎖定畫面遠端輸入密碼
        登入時啟動
        正在下載 v{version}… {pct}%
        正在驗證更新…
        正在安裝並重新啟動…
        已是最新版本
        Deep Remote Viewer {version} 已是目前最新版本。
        好
        複製給 AI 排錯
        已複製 · 貼給 AI
        喚醒
        已透過 {host} 傳送喚醒封包
        無同網段中繼
        喚醒失敗
        剛剛
        {n} 分鐘前
        {n} 小時前
        {n} 天前
        設定
        這台 Mac
        檢視器
        一般
        瀏覽器
        取消
        開啟方式
        系統預設
        瀏覽器無法使用
        重複使用現有檢視器視窗
        適用於這台 Mac 上的所有裝置。重複使用視窗需要輔助使用權限和所選瀏覽器中相符的視窗。
        請在設定中選擇可用的瀏覽器後再試一次。
        服務已安裝
        服務未安裝
        需要核准
        服務無法使用
        安裝服務
        移除服務
        開啟登入項目
        在這台 Mac 上安裝具有特殊權限的背景服務，即可在鎖定畫面遠端輸入密碼。需要管理員核准。
        移除服務後，將無法在這台 Mac 的鎖定畫面遠端輸入密碼。
        找不到服務
        共享 {name}
        {name}（本機）
        直連
        重新整理裝置
        已開啟
        已關閉
        需要核准
        未知
        遠端 Mac 的服務已啟用。仍需在鎖定畫面輸入密碼。
        服務已關閉。請在遠端 Mac 的遠端解鎖設定中安裝。
        請在遠端 Mac 的登入項目中核准此服務。
        目前沒有狀態。舊版不會回報遠端解鎖狀態。
        外觀
        跟隨系統
        淺色
        深色
        此 Mac 的遠端解鎖
        """),
        ("ja", """
        Deep Remote Viewer · ローカル
        Deep Remote Viewer · {count} 件接続中
        デバイスを検索中…
        他にオンラインの Deep Remote Viewer デバイスはありません
        {name} · この Mac を操作中
        {name} · 利用不可
        Deep Remote Viewer を開く…
        Tailscale に接続
        アップデートを確認…
        アップデートあり (v{version})…
        Deep Remote Viewer を終了
        {count} 件接続中
        準備完了
        設定が必要
        オフライン
        macOS の権限が必要です
        画面収録
        この Mac の画面を表示
        アクセシビリティ
        マウスとキーボードを操作
        許可
        許可済み
        この Mac を共有
        スマホでスキャンするか、リンクをコピー
        Tailscale に接続中…
        コピー済み
        リンクをコピー
        Tailscale 管理画面で HTTPS 証明書を有効にしてください
        管理画面を開く
        ダイレクト接続
        全インターフェース有効 · 共有するアドレスを選択
        Wi-Fi、EasyTier、NetBird、WireGuard にも対応
        アクセストークンをリセットし既存ブラウザを切断
        クリックしてポートを変更
        ダイレクトネットワークポート
        適用
        1024-65535（{servePorts} と {controlPorts} を除く）
        1024〜65535 のポートを入力してください（{servePorts}・{controlPorts} は不可）。
        マイデバイス
        他のデバイスを検索中…
        他のデバイスがまだありません
        別のデバイスで Deep Remote Viewer を開くか、この Mac を共有してスマートフォンから接続します。
        この Mac を操作中
        オンライン
        オフライン
        接続
        接続済み
        表示
        リモートロック解除
        macOS のロック画面でリモートからパスワード入力を許可
        ログイン時に起動
        v{version} をダウンロード中… {pct}%
        アップデートを検証中…
        インストールして再起動中…
        最新バージョンです
        Deep Remote Viewer {version} は現在最新です。
        OK
        AI にコピーして診断
        コピー済み · AI に貼り付け
        スリープ解除
        {host} 経由でウェイクパケットを送信しました
        同一LANに中継なし
        ウェイク失敗
        たった今
        {n}分前
        {n}時間前
        {n}日前
        設定
        この Mac
        ビューア
        一般
        ブラウザ
        キャンセル
        開くブラウザ
        システムのデフォルト
        ブラウザを利用できません
        既存のビューアウインドウを再利用
        この Mac のすべての接続先に適用します。再利用にはアクセシビリティの許可と、選択したブラウザで一致するウインドウが必要です。
        設定で利用可能なブラウザを選んで再試行してください。
        インストール済み
        未インストール
        承認が必要
        サービスを利用できません
        サービスをインストール
        サービスを削除
        ログイン項目を開く
        この Mac のロック画面でパスワードをリモート入力するために、特権バックグラウンドサービスをインストールします。管理者の承認が必要です。
        サービスを削除すると、この Mac のロック画面でパスワードをリモート入力できなくなります。
        サービスが見つかりません
        {name} を共有
        {name}（自分）
        直接接続
        デバイスを更新
        オン
        オフ
        承認が必要
        不明
        リモート Mac のサービスは有効です。ロック画面ではパスワードが必要です。
        サービスはオフです。リモート Mac のリモートロック解除設定でインストールしてください。
        リモート Mac のログイン項目でサービスを承認してください。
        現在の状態は不明です。旧バージョンは状態を報告しません。
        外観
        システム
        ライト
        ダーク
        このMacのリモートロック解除
        """),
        ("ko", """
        Deep Remote Viewer · 로컬
        Deep Remote Viewer · {count}개 연결됨
        데스크톱 검색 중…
        온라인 상태인 다른 Deep Remote Viewer 기기가 없습니다
        {name} · 이 Mac 제어 중
        {name} · 사용 불가
        Deep Remote Viewer 열기…
        Tailscale 연결
        업데이트 확인…
        업데이트 가능 (v{version})…
        Deep Remote Viewer 종료
        {count}개 연결됨
        준비됨
        설정 필요
        오프라인
        macOS 권한 필요
        화면 기록
        이 Mac 화면 보기
        손쉬운 사용
        마우스 및 키보드 제어
        허용
        허용됨
        이 Mac 공유
        휴대폰으로 스캔하거나 링크 복사
        Tailscale에 연결 중…
        복사됨
        링크 복사
        Tailscale 관리 콘솔에서 HTTPS 인증서를 활성화하세요
        콘솔 열기
        직접 네트워크
        모든 인터페이스 활성 · 공유할 주소 선택
        Wi-Fi, EasyTier, NetBird 또는 WireGuard 허용
        액세스 토큰 재설정 및 기존 브라우저 로그아웃
        클릭하여 포트 변경
        직접 네트워크 포트
        적용
        1024-65535 ({servePorts}, {controlPorts} 제외)
        1024~65535 사이의 포트를 입력하세요 ({servePorts}, {controlPorts} 제외).
        내 기기
        다른 Mac 검색 중…
        다른 기기가 아직 없습니다
        다른 기기에서 Deep Remote Viewer를 열거나 이 Mac을 공유하여 휴대폰에서 연결하세요.
        이 Mac 제어 중
        온라인
        오프라인
        연결
        연결됨
        전환
        원격 잠금 해제
        macOS 잠금 화면에서 원격으로 암호 입력 허용
        로그인 시 실행
        v{version} 다운로드 중… {pct}%
        업데이트 확인 중…
        설치 및 재시작 중…
        최신 버전입니다
        Deep Remote Viewer {version}은(는) 현재 최신 버전입니다.
        확인
        AI에 복사하여 해결
        복사됨 · AI에 붙여넣기
        깨우기
        {host}을(를) 통해 깨우기 패킷을 보냈습니다
        같은 LAN 릴레이 없음
        깨우기 실패
        방금 전
        {n}분 전
        {n}시간 전
        {n}일 전
        설정
        이 Mac
        뷰어
        일반
        브라우저
        취소
        다음으로 열기
        시스템 기본값
        브라우저 사용 불가
        기존 뷰어 윈도우 재사용
        이 Mac의 모든 기기에 적용됩니다. 재사용하려면 손쉬운 사용 권한과 선택한 브라우저에 일치하는 윈도우가 필요합니다.
        설정에서 사용 가능한 브라우저를 선택하고 다시 시도하세요.
        서비스 설치됨
        서비스 미설치
        승인 필요
        서비스 사용 불가
        서비스 설치
        서비스 제거
        로그인 항목 열기
        이 Mac의 잠금 화면에서 원격으로 암호를 입력하려면 관리자 권한이 있는 백그라운드 서비스를 설치하세요. 관리자 승인이 필요합니다.
        서비스를 제거하면 이 Mac의 잠금 화면에서 원격으로 암호를 입력할 수 없습니다.
        서비스를 찾을 수 없음
        {name} 공유
        {name}(나)
        직접 연결
        기기 새로 고침
        켬
        끔
        승인 필요
        알 수 없음
        원격 Mac에서 서비스가 활성화되어 있습니다. 잠금 화면에서 암호가 필요합니다.
        서비스가 꺼져 있습니다. 원격 Mac의 원격 잠금 해제 설정에서 설치하세요.
        원격 Mac의 로그인 항목에서 서비스를 승인하세요.
        현재 상태를 알 수 없습니다. 이전 버전에서는 상태를 알리지 않습니다.
        화면 모드
        시스템
        라이트
        다크
        이 Mac 원격 잠금 해제
        """),
        ("de", """
        Deep Remote Viewer · Lokal
        Deep Remote Viewer · {count} verbunden
        Suche Desktops…
        Keine weiteren Deep Remote Viewer-Geräte online
        {name} · Steuert diesen Mac
        {name} · Nicht verfügbar
        Deep Remote Viewer öffnen…
        Mit Tailscale verbinden
        Nach Updates suchen…
        Update verfügbar (v{version})…
        Deep Remote Viewer beenden
        {count} verbunden
        Bereit
        Einrichtung
        Offline
        macOS-Berechtigungen erforderlich
        Bildschirmaufnahme
        Bildschirm anzeigen
        Bedienungshilfen
        Maus & Tastatur steuern
        Erlauben
        Erlaubt
        Diesen Mac teilen
        Mit dem Handy scannen oder Link kopieren
        Verbinde mit Tailscale…
        Kopiert
        Link kopieren
        HTTPS-Zertifikate in der Tailscale-Konsole aktivieren
        Konsole öffnen
        Direktnetzwerk
        Alle Schnittstellen aktiv · Adresse zum Teilen wählen
        Auch WLAN, EasyTier, NetBird oder WireGuard zulassen
        Zugriffstoken zurücksetzen und aktive Browser abmelden
        Klicken zum Ändern des Ports
        Direct-Network-Port
        Anwenden
        1024-65535 (ohne {servePorts} und {controlPorts})
        Gib einen Port zwischen 1024 und 65535 ein (nicht {servePorts} oder {controlPorts}).
        Meine Geräte
        Suche nach anderen Macs…
        Noch keine anderen Geräte
        Öffne Deep Remote Viewer auf einem anderen Gerät oder teile diesen Mac für den Zugriff per Smartphone.
        Steuert diesen Mac
        Online
        Offline
        Verbinden
        Verbunden
        Anzeigen
        Fernentsperrung
        Passworteingabe auf dem macOS-Sperrbildschirm erlauben
        Beim Start öffnen
        Lade v{version}… {pct}%
        Überprüfe Update…
        Installiere & starte neu…
        Aktuell
        Deep Remote Viewer {version} ist die neueste Version.
        OK
        Für KI kopieren
        Kopiert · In KI einfügen
        Aufwecken
        Wake-Paket über {host} gesendet
        Kein LAN-Relay
        Aufwecken fehlgeschlagen
        gerade eben
        vor {n} Min.
        vor {n} Std.
        vor {n} T.
        Einstellungen
        Dieser Mac
        Viewer
        Allgemein
        Browser
        Abbrechen
        Öffnen mit
        Systemstandard
        Browser nicht verfügbar
        Vorhandenes Viewer-Fenster verwenden
        Gilt für alle Geräte auf diesem Mac. Erfordert die Freigabe der Bedienungshilfen und ein passendes Fenster im gewählten Browser.
        Bitte in den Einstellungen einen verfügbaren Browser wählen und erneut versuchen.
        Dienst installiert
        Dienst nicht installiert
        Genehmigung nötig
        Dienst nicht verfügbar
        Dienst installieren
        Dienst entfernen
        Anmeldeobjekte öffnen
        Ein Hintergrunddienst mit erhöhten Rechten ermöglicht die Passworteingabe aus der Ferne am Sperrbildschirm dieses Mac. Die Installation erfordert die Zustimmung eines Administrators.
        Nach dem Entfernen ist die Passworteingabe aus der Ferne am Sperrbildschirm dieses Mac nicht mehr möglich.
        Dienst nicht gefunden
        {name} teilen
        {name} (hier)
        Direkt
        Geräte aktualisieren
        Ein
        Aus
        Freigabe nötig
        Unbekannt
        Der Dienst ist auf dem entfernten Mac aktiviert. Das Passwort ist weiterhin erforderlich.
        Der Dienst ist aus. Installiere ihn auf dem entfernten Mac in den Einstellungen für die Fernentsperrung.
        Gib den Dienst auf dem entfernten Mac unter Anmeldeobjekte frei.
        Kein aktueller Status verfügbar. Ältere Versionen melden die Fernentsperrung nicht.
        Erscheinungsbild
        System
        Hell
        Dunkel
        Fernentsperrung auf diesem Mac
        """),
        ("fr", """
        Deep Remote Viewer · Local
        Deep Remote Viewer · {count} connecté(s)
        Recherche d’appareils…
        Aucun autre appareil Deep Remote Viewer en ligne
        {name} · Contrôle ce Mac
        {name} · Indisponible
        Ouvrir Deep Remote Viewer…
        Se connecter à Tailscale
        Rechercher des mises à jour…
        Mise à jour disponible (v{version})…
        Quitter Deep Remote Viewer
        {count} connecté(s)
        Prêt
        Configuration
        Hors ligne
        Autorisations macOS requises
        Enregistrement d’écran
        Afficher l’écran de ce Mac
        Accessibilité
        Contrôler souris et clavier
        Autoriser
        Autorisé
        Partager ce Mac
        Scannez avec votre téléphone ou copiez le lien
        Connexion à Tailscale…
        Copié
        Copier le lien
        Activez les certificats HTTPS dans la console Tailscale
        Ouvrir la console
        Réseau direct
        Toutes les interfaces actives · choisissez une adresse
        Autoriser aussi Wi-Fi, EasyTier, NetBird ou WireGuard
        Réinitialiser le jeton et déconnecter les navigateurs
        Cliquer pour modifier le port
        Port du réseau direct
        Appliquer
        1024-65535 (hors {servePorts} et {controlPorts})
        Saisissez un port entre 1024 et 65535 (hors {servePorts} et {controlPorts}).
        Mes appareils
        Recherche d’autres Mac…
        Aucun autre appareil
        Ouvrez Deep Remote Viewer sur un autre appareil ou partagez ce Mac pour vous connecter depuis votre téléphone.
        Contrôle ce Mac
        En ligne
        Hors ligne
        Connecter
        Connecté
        Afficher
        Déverrouillage distant
        Autoriser la saisie du mot de passe sur l’écran verrouillé
        Ouvrir au démarrage
        Téléchargement v{version}… {pct}%
        Vérification…
        Installation et redémarrage…
        À jour
        Deep Remote Viewer {version} est la dernière version disponible.
        OK
        Copier pour l’IA
        Copié · Coller dans l’IA
        Réveiller
        Paquet d’éveil envoyé via {host}
        Aucun relais LAN
        Échec du réveil
        à l’instant
        il y a {n} min
        il y a {n} h
        il y a {n} j
        Réglages
        Ce Mac
        Visionneuse
        Général
        Navigateur
        Annuler
        Ouvrir avec
        Défaut du système
        Navigateur indisponible
        Réutiliser la fenêtre de la visionneuse
        Ce choix vaut pour tous les appareils sur ce Mac. La réutilisation nécessite un accès à l’accessibilité et une fenêtre correspondante dans le navigateur choisi.
        Sélectionnez un navigateur disponible dans les réglages et réessayez.
        Service installé
        Service non installé
        Autorisation requise
        Service indisponible
        Installer le service
        Supprimer le service
        Ouvrir les éléments d’ouverture
        Installez un service en arrière-plan avec des privilèges élevés pour saisir votre mot de passe à distance sur l’écran verrouillé de ce Mac. Un administrateur doit approuver cette opération.
        Supprimer le service désactive la saisie à distance du mot de passe sur l’écran verrouillé de ce Mac.
        Service introuvable
        Partager {name}
        {name} (vous)
        Direct
        Actualiser les appareils
        Activé
        Désactivé
        Autorisation requise
        Inconnu
        Le service est activé sur le Mac distant. Le mot de passe reste nécessaire.
        Installez le service dans les réglages de déverrouillage du Mac distant.
        Autorisez le service dans les éléments d’ouverture du Mac distant.
        État indisponible. Les anciennes versions ne signalent pas le déverrouillage à distance.
        Apparence
        Système
        Clair
        Sombre
        Déverrouillage à distance sur ce Mac
        """),
        ("es", """
        Deep Remote Viewer · Local
        Deep Remote Viewer · {count} conectado(s)
        Buscando equipos…
        No hay otros equipos Deep Remote Viewer en línea
        {name} · Controlando este Mac
        {name} · No disponible
        Abrir Deep Remote Viewer…
        Conectar a Tailscale
        Buscar actualizaciones…
        Actualización disponible (v{version})…
        Salir de Deep Remote Viewer
        {count} conectado(s)
        Listo
        Configuración
        Sin conexión
        Se requieren permisos de macOS
        Grabación de pantalla
        Ver la pantalla de este Mac
        Accesibilidad
        Controlar ratón y teclado
        Permitir
        Permitido
        Compartir este Mac
        Escanea con tu teléfono o copia el enlace
        Conectando a Tailscale…
        Copiado
        Copiar enlace
        Activa los certificados HTTPS en la consola de Tailscale
        Abrir consola
        Red directa
        Todas las interfaces activas · elige una dirección
        Permitir también Wi-Fi, EasyTier, NetBird o WireGuard
        Restablecer token y cerrar sesiones activas
        Haz clic para cambiar el puerto
        Puerto de red directa
        Aplicar
        1024-65535 (excepto {servePorts} y {controlPorts})
        Introduce un puerto entre 1024 y 65535 (no {servePorts} ni {controlPorts}).
        Mis dispositivos
        Buscando otros Mac…
        Aún no hay otros dispositivos
        Abre Deep Remote Viewer en otro dispositivo o comparte este Mac para conectarte desde el teléfono.
        Controlando este Mac
        En línea
        Sin conexión
        Conectar
        Conectado
        Mostrar
        Desbloqueo remoto
        Permitir escribir la contraseña en la pantalla bloqueada de macOS
        Iniciar al encender
        Descargando v{version}… {pct}%
        Verificando actualización…
        Instalando y reiniciando…
        Estás al día
        Deep Remote Viewer {version} es la versión más reciente.
        Aceptar
        Copiar para IA
        Copiado · Pegar en IA
        Despertar
        Paquete de activación enviado mediante {host}
        Sin relé LAN
        Error al despertar
        ahora mismo
        hace {n} min
        hace {n} h
        hace {n} d
        Ajustes
        Este Mac
        Visor
        General
        Navegador
        Cancelar
        Abrir con
        Predeterminado del sistema
        Navegador no disponible
        Reutilizar la ventana del visor
        Se aplica a todos los dispositivos de este Mac. Para reutilizar una ventana se requiere permiso de accesibilidad y una ventana coincidente en el navegador elegido.
        Elige un navegador disponible en Ajustes y vuelve a intentarlo.
        Servicio instalado
        Servicio no instalado
        Requiere aprobación
        Servicio no disponible
        Instalar servicio
        Eliminar servicio
        Abrir ítems de inicio
        Instala un servicio en segundo plano con privilegios elevados para introducir la contraseña a distancia en la pantalla de bloqueo de este Mac. Se requiere la aprobación de un administrador.
        Si eliminas el servicio, ya no podrás introducir la contraseña a distancia en la pantalla de bloqueo de este Mac.
        Servicio no encontrado
        Compartir {name}
        {name} (tú)
        Directa
        Actualizar dispositivos
        Activado
        Desactivado
        Requiere aprobación
        Desconocido
        El servicio está activado en el Mac remoto. Todavía necesitas la contraseña.
        Instala el servicio en los ajustes de desbloqueo remoto del Mac remoto.
        Aprueba el servicio en los ítems de inicio del Mac remoto.
        Estado no disponible. Las versiones anteriores no indican el desbloqueo remoto.
        Apariencia
        Sistema
        Claro
        Oscuro
        Desbloqueo remoto en este Mac
        """),
        ("pt", """
        Deep Remote Viewer · Local
        Deep Remote Viewer · {count} conectado(s)
        Procurando computadores…
        Nenhum outro computador Deep Remote Viewer online
        {name} · Controlando este Mac
        {name} · Indisponível
        Abrir Deep Remote Viewer…
        Conectar ao Tailscale
        Verificar atualizações…
        Atualização disponível (v{version})…
        Sair do Deep Remote Viewer
        {count} conectado(s)
        Pronto
        Configurar
        Offline
        Permissões do macOS necessárias
        Gravação de Tela
        Ver a tela deste Mac
        Acessibilidade
        Controlar mouse e teclado
        Permitir
        Permitido
        Compartilhar este Mac
        Escaneie com seu celular ou copie o link
        Conectando ao Tailscale…
        Copiado
        Copiar link
        Ative os certificados HTTPS no console do Tailscale
        Abrir console
        Rede direta
        Todas as interfaces ativas · escolha um endereço
        Permitir também Wi-Fi, EasyTier, NetBird ou WireGuard
        Redefinir token de acesso e desconectar navegadores
        Clique para alterar a porta
        Porta de rede direta
        Aplicar
        1024-65535 (exceto {servePorts} e {controlPorts})
        Digite uma porta entre 1024 e 65535 (não {servePorts} nem {controlPorts}).
        Meus dispositivos
        Procurando seus outros Macs…
        Nenhum outro dispositivo ainda
        Abra o Deep Remote Viewer em outro dispositivo ou compartilhe este Mac para conectar pelo celular.
        Controlando este Mac
        Online
        Offline
        Conectar
        Conectado
        Mostrar
        Desbloqueio remoto
        Permitir digitar sua senha na tela bloqueada do macOS
        Iniciar com o sistema
        Baixando v{version}… {pct}%
        Verificando atualização…
        Instalando e reiniciando…
        Você está atualizado
        Deep Remote Viewer {version} já é a versão mais recente.
        OK
        Copiar para IA
        Copiado · Colar na IA
        Acordar
        Pacote de ativação enviado via {host}
        Sem relé LAN
        Falha ao acordar
        agora
        há {n} min
        há {n} h
        há {n} d
        Ajustes
        Este Mac
        Visualizador
        Geral
        Navegador
        Cancelar
        Abrir com
        Padrão do sistema
        Navegador indisponível
        Reutilizar janela do visualizador
        Aplica-se a todos os dispositivos neste Mac. A reutilização exige permissão de acessibilidade e uma janela correspondente no navegador escolhido.
        Escolha um navegador disponível nos ajustes e tente novamente.
        Serviço instalado
        Serviço não instalado
        Aprovação necessária
        Serviço indisponível
        Instalar serviço
        Remover serviço
        Abrir itens de início
        Instale um serviço privilegiado em segundo plano para digitar sua senha remotamente na tela bloqueada deste Mac. É necessária a aprovação de um administrador.
        Remover o serviço impede a digitação remota da senha na tela bloqueada deste Mac.
        Serviço não encontrado
        Compartilhar {name}
        {name} (você)
        Direta
        Atualizar dispositivos
        Ativado
        Desativado
        Aprovação necessária
        Desconhecido
        O serviço está ativado no Mac remoto. A senha ainda é necessária.
        Instale o serviço nos ajustes de desbloqueio remoto do Mac remoto.
        Aprove o serviço nos itens de início do Mac remoto.
        Estado indisponível. Versões antigas não informam o desbloqueio remoto.
        Aparência
        Sistema
        Claro
        Escuro
        Desbloqueio remoto neste Mac
        """),
    ]
}
