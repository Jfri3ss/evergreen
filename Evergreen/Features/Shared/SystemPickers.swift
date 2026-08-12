import SwiftUI
import ContactsUI
import EventKitUI

// Both pickers here run OUT-OF-PROCESS system UI (iOS 17+): the app never
// requests Contacts or Calendar permission, and receives only what the user
// explicitly picks. This is deliberate — see docs/SECURITY.md.

// MARK: - Contacts

/// System contact picker for filling the care team without typing.
struct ContactPickerView: UIViewControllerRepresentable {
    struct PickedContact {
        let name: String
        let phone: String
        let organization: String
    }

    let onPick: (PickedContact) -> Void

    func makeUIViewController(context: Context) -> CNContactPickerViewController {
        let picker = CNContactPickerViewController()
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: CNContactPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onPick: onPick)
    }

    final class Coordinator: NSObject, CNContactPickerDelegate {
        let onPick: (PickedContact) -> Void

        init(onPick: @escaping (PickedContact) -> Void) {
            self.onPick = onPick
        }

        func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) {
            onPick(PickedContact(
                name: CNContactFormatter.string(from: contact, style: .fullName) ?? "",
                phone: contact.phoneNumbers.first?.value.stringValue ?? "",
                organization: contact.organizationName
            ))
        }
    }
}

// MARK: - Calendar

/// What to prefill in the system event editor. Identifiable so views can
/// drive `.sheet(item:)` from a tapped appointment.
struct CalendarEventDraft: Identifiable {
    let id = UUID()
    let title: String
    let date: Date
    let location: String
    let notes: String

    init(title: String, date: Date, location: String = "", notes: String = "") {
        self.title = title
        self.date = date
        self.location = location
        self.notes = notes
    }
}

/// System event-edit sheet, prefilled from a timeline appointment. The save
/// happens inside the system UI; the app never touches the calendar store.
struct CalendarEventComposer: UIViewControllerRepresentable {
    let draft: CalendarEventDraft

    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let store = EKEventStore()
        let event = EKEvent(eventStore: store)
        event.title = draft.title
        event.startDate = draft.date
        event.endDate = draft.date.addingTimeInterval(60 * 60)
        if !draft.location.isEmpty { event.location = draft.location }
        if !draft.notes.isEmpty { event.notes = draft.notes }

        let controller = EKEventEditViewController()
        controller.eventStore = store
        controller.event = event
        controller.editViewDelegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: EKEventEditViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(dismiss: dismiss)
    }

    final class Coordinator: NSObject, EKEventEditViewDelegate {
        let dismiss: DismissAction

        init(dismiss: DismissAction) {
            self.dismiss = dismiss
        }

        func eventEditViewController(
            _ controller: EKEventEditViewController,
            didCompleteWith action: EKEventEditViewAction
        ) {
            dismiss()
        }
    }
}
