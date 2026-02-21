import UIKit

class MainTabBarController: UITabBarController {
    let appContext = SecureChatAppContext()
    private var chatController: ChatTimelineViewController?
    private var sessionsController: SessionManagementViewController?
    private var settingsController: SettingsViewController?

    override func viewDidLoad() {
        super.viewDidLoad()
        configureTabs()
        configureAppearance()
        NotificationCenter.default.addObserver(self, selector: #selector(updateTabTitles), name: .secureChatStateDidChange, object: appContext)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    private func configureTabs() {
        let chat = ChatTimelineViewController(context: appContext)
        let sessions = SessionManagementViewController(context: appContext)
        let settings = SettingsViewController(context: appContext)
        chatController = chat
        sessionsController = sessions
        settingsController = settings

        let chatNav = UINavigationController(rootViewController: chat)
        let sessionsNav = UINavigationController(rootViewController: sessions)
        let settingsNav = UINavigationController(rootViewController: settings)

        chat.tabBarItem = UITabBarItem(title: nil, image: UIImage(systemName: "message.fill"), selectedImage: UIImage(systemName: "message.fill"))
        sessions.tabBarItem = UITabBarItem(title: nil, image: UIImage(systemName: "person.2.fill"), selectedImage: UIImage(systemName: "person.2.fill"))
        settings.tabBarItem = UITabBarItem(title: nil, image: UIImage(systemName: "gearshape.fill"), selectedImage: UIImage(systemName: "gearshape.fill"))

        viewControllers = [chatNav, sessionsNav, settingsNav]
        updateTabTitles()
    }

    private func configureAppearance() {
        tabBar.tintColor = UIColor(red: 0.13, green: 0.68, blue: 0.33, alpha: 1.0)
        tabBar.backgroundColor = .systemBackground
    }

    @objc private func updateTabTitles() {
        chatController?.tabBarItem.title = appContext.localizer.text("Chat")
        sessionsController?.tabBarItem.title = appContext.localizer.text("Sessions")
        settingsController?.tabBarItem.title = appContext.localizer.text("Settings")
    }
}
