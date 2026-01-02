//
//  OrderFoodIntent.swift
//  Street Food Pune - Siri Integration
//
//  This App Intent allows users to place orders via Siri.
//  Supported phrases:
//  - "Order lunch from Street Food Pune"
//  - "Order 2 vada pav from Street Food Pune"
//  - "Order dinner from Street Food Pune"
//

import AppIntents
import Foundation

/// App Intent for ordering food via Siri
@available(iOS 16.0, *)
struct OrderFoodIntent: AppIntent {
    static var title: LocalizedStringResource = "Order Food"
    static var description = IntentDescription("Place a food order from Street Food Pune")
    
    // Make this intent searchable through Shortcuts and Siri
    static var openAppWhenRun: Bool = true
    
    // Parameters
    @Parameter(title: "Meal Type", description: "Lunch or Dinner")
    var mealType: MealTypeEntity?
    
    @Parameter(title: "Items", description: "Food items to order")
    var items: String?
    
    @Parameter(title: "Quantity", description: "Number of items")
    var quantity: Int?
    
    // Siri short phrases
    static var parameterSummary: some ParameterSummary {
        Summary("Order \(\.$mealType) from Street Food Pune")
    }
    
    // Main execution
    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        // Build order request
        let orderRequest = OrderRequest(
            mealType: mealType?.id ?? "lunch",
            items: items,
            quantity: quantity ?? 1
        )
        
        // Call backend API
        do {
            let response = try await APIClient.shared.placeOrder(request: orderRequest)
            
            if response.success {
                return .result(dialog: IntentDialog(
                    "Order placed! \(response.message). Your order number is \(response.orderNumber ?? "pending"). Pay ₹\(response.total ?? 0) at the counter."
                ))
            } else {
                return .result(dialog: IntentDialog(
                    response.message ?? "Sorry, I couldn't place your order. Please try the app."
                ))
            }
        } catch {
            return .result(dialog: IntentDialog(
                "Sorry, I couldn't connect to Street Food Pune right now. Please open the app to order."
            ))
        }
    }
}

// MARK: - Meal Type Entity

@available(iOS 16.0, *)
struct MealTypeEntity: AppEntity {
    var id: String
    var name: String
    
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Meal Type"
    static var defaultQuery = MealTypeQuery()
    
    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)")
    }
    
    static let lunch = MealTypeEntity(id: "lunch", name: "Lunch")
    static let dinner = MealTypeEntity(id: "dinner", name: "Dinner")
}

@available(iOS 16.0, *)
struct MealTypeQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [MealTypeEntity] {
        return identifiers.compactMap { id in
            if id == "lunch" { return .lunch }
            if id == "dinner" { return .dinner }
            return nil
        }
    }
    
    func suggestedEntities() async throws -> [MealTypeEntity] {
        return [.lunch, .dinner]
    }
}

// MARK: - API Client

struct OrderRequest {
    let mealType: String
    let items: String?
    let quantity: Int
}

struct OrderResponse: Codable {
    let success: Bool
    let message: String?
    let orderNumber: String?
    let total: Double?
}

class APIClient {
    static let shared = APIClient()
    private let baseURL = "http://localhost:8000/api"
    
    func placeOrder(request: OrderRequest) async throws -> OrderResponse {
        // Build request body
        var components = URLComponents(string: "\(baseURL)/ai/voice")!
        
        let message = request.items != nil 
            ? "Order \(request.quantity) \(request.items!) for \(request.mealType)"
            : "Order \(request.mealType)"
        
        var urlRequest = URLRequest(url: components.url!)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.httpBody = try JSONEncoder().encode([
            "transcribed_text": message,
            "session_id": "siri"
        ])
        
        let (data, _) = try await URLSession.shared.data(for: urlRequest)
        
        // Parse Gemini response
        let aiResponse = try JSONDecoder().decode(AIResponse.self, from: data)
        
        return OrderResponse(
            success: aiResponse.orderReady ?? false,
            message: aiResponse.messageToUser,
            orderNumber: nil,  // Will be assigned after order creation
            total: aiResponse.total
        )
    }
}

struct AIResponse: Codable {
    let messageToUser: String?
    let orderReady: Bool?
    let total: Double?
    
    enum CodingKeys: String, CodingKey {
        case messageToUser = "message_to_user"
        case orderReady = "order_ready"
        case total
    }
}

// MARK: - App Shortcuts Provider

@available(iOS 16.0, *)
struct StreetFoodShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OrderFoodIntent(),
            phrases: [
                "Order from \(.applicationName)",
                "Order lunch from \(.applicationName)",
                "Order dinner from \(.applicationName)",
                "Get food from \(.applicationName)"
            ],
            shortTitle: "Order Food",
            systemImageName: "fork.knife"
        )
    }
}
