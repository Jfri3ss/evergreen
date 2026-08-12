import UIKit

/// Renders the one-page (paginating if needed) ER handoff PDF: everything an intake
/// desk asks for, generated live from the profile so it can never be stale.
enum EmergencyPDFExporter {
    static func render(for recipient: CareRecipient) -> URL {
        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792) // US Letter, 72 dpi
        let margin: CGFloat = 48
        let contentWidth = pageRect.width - margin * 2

        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("Emergency Profile — \(recipient.name).pdf")

        let titleFont = UIFont.systemFont(ofSize: 22, weight: .bold)
        let headerFont = UIFont.systemFont(ofSize: 13, weight: .bold)
        let bodyFont = UIFont.systemFont(ofSize: 11, weight: .regular)

        try? renderer.writePDF(to: url) { ctx in
            ctx.beginPage()
            var y: CGFloat = margin

            func draw(_ text: String, font: UIFont, color: UIColor = .black, spacingAfter: CGFloat = 4) {
                let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
                let bounding = (text as NSString).boundingRect(
                    with: CGSize(width: contentWidth, height: .greatestFiniteMagnitude),
                    options: [.usesLineFragmentOrigin, .usesFontLeading],
                    attributes: attributes,
                    context: nil
                )
                if y + bounding.height > pageRect.height - margin {
                    ctx.beginPage()
                    y = margin
                }
                (text as NSString).draw(
                    in: CGRect(x: margin, y: y, width: contentWidth, height: bounding.height),
                    withAttributes: attributes
                )
                y += bounding.height + spacingAfter
            }

            func section(_ title: String) {
                y += 10
                draw(title.uppercased(), font: headerFont, color: UIColor(red: 0.11, green: 0.37, blue: 0.28, alpha: 1))
            }

            draw("EMERGENCY PROFILE — \(recipient.name)", font: titleFont, spacingAfter: 2)

            var identity: [String] = []
            if let birthDate = recipient.birthDate {
                identity.append("DOB: \(birthDate.formatted(date: .abbreviated, time: .omitted))")
            }
            if let age = recipient.age { identity.append("Age: \(age)") }
            if !recipient.bloodType.isEmpty { identity.append("Blood type: \(recipient.bloodType)") }
            draw(identity.joined(separator: "   ·   "), font: bodyFont, color: .darkGray, spacingAfter: 2)
            draw("Generated \(Date.now.formatted(date: .abbreviated, time: .shortened)) by Evergreen", font: bodyFont, color: .gray)

            let allergies = recipient.allergies ?? []
            section("Allergies")
            if allergies.isEmpty {
                draw("No known allergies recorded.", font: bodyFont)
            }
            for allergy in allergies {
                let reaction = allergy.reaction.isEmpty ? "" : " — \(allergy.reaction)"
                draw("• \(allergy.name) (\(allergy.severity.rawValue))\(reaction)", font: bodyFont)
            }

            section("Conditions")
            for condition in recipient.conditions ?? [] {
                let since = condition.diagnosedYear.map { " (since \($0))" } ?? ""
                draw("• \(condition.name)\(since)", font: bodyFont)
            }

            section("Current Medications")
            for med in (recipient.medications ?? []).filter(\.isActive) {
                var line = "• \(med.name) \(med.dosage)"
                if !med.schedule.isEmpty { line += " — \(med.schedule)" }
                if !med.purpose.isEmpty { line += " (\(med.purpose))" }
                draw(line, font: bodyFont)
            }

            section("Insurance")
            for policy in recipient.insurancePolicies ?? [] {
                var line = "• \(policy.carrier) \(policy.planName)"
                if !policy.memberID.isEmpty { line += " — Member ID \(policy.memberID)" }
                if !policy.groupNumber.isEmpty { line += ", Group \(policy.groupNumber)" }
                draw(line, font: bodyFont)
            }

            section("Care Team & Contacts")
            for contact in recipient.contacts ?? [] {
                var line = "• \(contact.name) — \(contact.role.rawValue)"
                if !contact.specialty.isEmpty { line += " (\(contact.specialty))" }
                if !contact.phone.isEmpty { line += " — \(contact.phone)" }
                draw(line, font: bodyFont)
            }

            if !recipient.notes.isEmpty {
                section("Notes")
                draw(recipient.notes, font: bodyFont)
            }
        }
        return url
    }
}
