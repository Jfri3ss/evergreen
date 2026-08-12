import Foundation
import SwiftData

enum ContactRole: String, Codable, CaseIterable, Identifiable {
    case primaryDoctor = "Primary Doctor"
    case specialist = "Specialist"
    case pharmacy = "Pharmacy"
    case emergencyContact = "Emergency Contact"
    case powerOfAttorney = "Power of Attorney"
    case homeCare = "Home Care"
    case other = "Other"
    var id: String { rawValue }
}

@Model
final class CareContact {
    var name: String = ""
    var roleRaw: String = ContactRole.other.rawValue
    var specialty: String = ""    // "Cardiology"
    var phone: String = ""
    var organization: String = "" // "Mercy General"
    var notes: String = ""
    var recipient: CareRecipient?

    init(name: String = "", role: ContactRole = .other, phone: String = "") {
        self.name = name
        self.roleRaw = role.rawValue
        self.phone = phone
    }

    var role: ContactRole {
        get { ContactRole(rawValue: roleRaw) ?? .other }
        set { roleRaw = newValue.rawValue }
    }
}

@Model
final class InsurancePolicy {
    var carrier: String = ""      // "Medicare", "Blue Cross"
    var planName: String = ""     // "Part B", "Medigap Plan G"
    var memberID: String = ""
    var groupNumber: String = ""
    var phone: String = ""
    var notes: String = ""
    var recipient: CareRecipient?

    init(carrier: String = "", planName: String = "", memberID: String = "") {
        self.carrier = carrier
        self.planName = planName
        self.memberID = memberID
    }
}
