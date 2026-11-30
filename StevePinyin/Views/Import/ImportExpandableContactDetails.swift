import Contacts
import SwiftUI

struct ImportExpandableContactDetails: View {
    let contact: CNContact

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Divider()
                .padding(.horizontal, 12)

            if contact.isKeyAvailable(CNContactPhoneNumbersKey), contact.phoneNumbers.isEmpty == false {
                ForEach(contact.phoneNumbers, id: \.identifier) { phone in
                    Label(phone.value.stringValue, systemImage: "phone.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 12)
                }
            }

            if contact.isKeyAvailable(CNContactEmailAddressesKey), contact.emailAddresses.isEmpty == false {
                ForEach(contact.emailAddresses, id: \.identifier) { email in
                    Label(email.value as String, systemImage: "envelope.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 12)
                }
            }
        }
    }
}
