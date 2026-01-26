import SwiftUI

@main
struct WriteThatDownApp: App {
    @StateObject private var storageService = StorageService.shared

    init() {
        configureAppearance()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, storageService.viewContext)
        }
    }

    private func configureAppearance() {
        // Theme colors as UIColor (converted from hex)
        let baseColor = UIColor(red: 238/255, green: 230/255, blue: 221/255, alpha: 1) // #EEE6DD
        let mantleColor = UIColor(red: 230/255, green: 219/255, blue: 209/255, alpha: 1) // #E6DBD1
        let textColor = UIColor(red: 87/255, green: 82/255, blue: 121/255, alpha: 1) // #575279
        let subtext0Color = UIColor(red: 121/255, green: 117/255, blue: 147/255, alpha: 1) // #797593
        let redColor = UIColor(red: 180/255, green: 99/255, blue: 122/255, alpha: 1) // #B4637A

        // Configure Navigation Bar
        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithOpaqueBackground()
        navAppearance.backgroundColor = baseColor
        navAppearance.shadowColor = .clear

        // Title styling
        navAppearance.titleTextAttributes = [
            .foregroundColor: textColor,
            .font: UIFont.systemFont(ofSize: 17, weight: .semibold)
        ]
        navAppearance.largeTitleTextAttributes = [
            .foregroundColor: redColor,
            .font: UIFont(name: "NewYork-Bold", size: 34) ?? UIFont.systemFont(ofSize: 34, weight: .bold)
        ]

        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
        UINavigationBar.appearance().compactAppearance = navAppearance
        UINavigationBar.appearance().tintColor = subtext0Color

        // Configure Tab Bar
        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithOpaqueBackground()
        tabAppearance.backgroundColor = mantleColor
        tabAppearance.shadowColor = .clear

        // Normal state
        tabAppearance.stackedLayoutAppearance.normal.iconColor = subtext0Color
        tabAppearance.stackedLayoutAppearance.normal.titleTextAttributes = [
            .foregroundColor: subtext0Color,
            .font: UIFont.systemFont(ofSize: 10, weight: .medium)
        ]

        // Selected state
        tabAppearance.stackedLayoutAppearance.selected.iconColor = redColor
        tabAppearance.stackedLayoutAppearance.selected.titleTextAttributes = [
            .foregroundColor: redColor,
            .font: UIFont.systemFont(ofSize: 10, weight: .semibold)
        ]

        UITabBar.appearance().standardAppearance = tabAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabAppearance

        // Configure Search Bar
        UITextField.appearance(whenContainedInInstancesOf: [UISearchBar.self]).backgroundColor = UIColor(red: 220/255, green: 211/255, blue: 203/255, alpha: 1) // Theme.surface0
    }
}
