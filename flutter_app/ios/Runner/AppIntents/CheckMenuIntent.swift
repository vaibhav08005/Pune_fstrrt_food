//
//  CheckMenuIntent.swift
//  Street Food Pune - Siri Integration
//
//  This App Intent allows users to check menu availability via Siri.
//  Supported phrases:
//  - "Is poha available at Street Food Pune?"
//  - "What's on the menu at Street Food Pune?"
//  - "Check menu at Street Food Pune"
//

import AppIntents
import Foundation

/// App Intent for checking menu availability via Siri
@available(iOS 16.0, *)
struct CheckMenuIntent: AppIntent {
    static var title: LocalizedStringResource = "Check Menu"
    static var description = IntentDescription("Check what's available at Street Food Pune")
    
    // Parameters
    @Parameter(title: "Item Name", description: "Specific item to check")
    var itemName: String?
    
    // Siri short phrases
    static var parameterSummary: some ParameterSummary {
        Summary("Check if \(\.$itemName) is available at Street Food Pune")
    }
    
    // Main execution
    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        do {
            let menu = try await MenuAPIClient.shared.fetchMenu()
            
            if let itemName = itemName {
                // Check specific item
                let item = menu.items.first { 
                    $0.nameEn.lowercased().contains(itemName.lowercased()) ||
                    $0.nameHi.contains(itemName) ||
                    $0.nameMr.contains(itemName)
                }
                
                if let item = item {
                    if item.isAvailable {
                        return .result(dialog: IntentDialog(
                            "Yes! \(item.nameEn) is available today for ₹\(Int(item.price)). Would you like to order it?"
                        ))
                    } else {
                        return .result(dialog: IntentDialog(
                            "Sorry, \(item.nameEn) is not available right now. Would you like something else?"
                        ))
                    }
                } else {
                    return .result(dialog: IntentDialog(
                        "I couldn't find \(itemName) on the menu. Today we have: \(menu.items.prefix(3).map { $0.nameEn }.joined(separator: ", ")) and more."
                    ))
                }
            } else {
                // List menu
                let availableItems = menu.items.filter { $0.isAvailable }
                let itemList = availableItems.prefix(5).map { "\($0.nameEn) (₹\(Int($0.price)))" }.joined(separator: ", ")
                
                var message = "Today's menu at Street Food Pune: \(itemList)."
                
                if menu.discountActive {
                    message += " \(Int(menu.discountPercentage))% discount is active right now!"
                }
                
                return .result(dialog: IntentDialog(message))
            }
        } catch {
            return .result(dialog: IntentDialog(
                "Sorry, I couldn't get the menu right now. Please try opening the app."
            ))
        }
    }
}

// MARK: - Menu API Client

class MenuAPIClient {
    static let shared = MenuAPIClient()
    private let baseURL = "http://localhost:8000/api"
    
    func fetchMenu() async throws -> MenuResponse {
        let url = URL(string: "\(baseURL)/menu")!
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(MenuResponse.self, from: data)
    }
}

// MARK: - Models

struct MenuResponse: Codable {
    let items: [MenuItemResponse]
    let currentMealType: String?
    let discountActive: Bool
    let discountPercentage: Double
    let message: String?
    
    enum CodingKeys: String, CodingKey {
        case items
        case currentMealType = "current_meal_type"
        case discountActive = "discount_active"
        case discountPercentage = "discount_percentage"
        case message
    }
}

struct MenuItemResponse: Codable {
    let id: Int
    let nameEn: String
    let nameHi: String
    let nameMr: String
    let price: Double
    let availableQuantity: Int
    let isAvailable: Bool
    let mealType: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case nameEn = "name_en"
        case nameHi = "name_hi"
        case nameMr = "name_mr"
        case price
        case availableQuantity = "available_quantity"
        case isAvailable = "is_available"
        case mealType = "meal_type"
    }
}

// MARK: - App Shortcuts Provider Extension

@available(iOS 16.0, *)
extension StreetFoodShortcuts {
    static var menuShortcuts: [AppShortcut] {
        [
            AppShortcut(
                intent: CheckMenuIntent(),
                phrases: [
                    "What's on the menu at \(.applicationName)",
                    "Check menu at \(.applicationName)",
                    "Is poha available at \(.applicationName)",
                    "What food does \(.applicationName) have"
                ],
                shortTitle: "Check Menu",
                systemImageName: "menucard"
            )
        ]
    }
}
