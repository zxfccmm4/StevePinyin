//
//  ContactResult.swift
//  StevePinyin
//
//  Created by Steve Zhou on 11/1/24.
//

import Foundation
import Contacts

extension CNContact {
    var safeGivenName: String {
        isKeyAvailable(CNContactGivenNameKey) ? givenName : ""
    }

    var safeFamilyName: String {
        isKeyAvailable(CNContactFamilyNameKey) ? familyName : ""
    }

    var safeNickname: String {
        isKeyAvailable(CNContactNicknameKey) ? nickname : ""
    }

    var safeOrganizationName: String {
        isKeyAvailable(CNContactOrganizationNameKey) ? organizationName : ""
    }

    var safePhoneticGivenName: String {
        isKeyAvailable(CNContactPhoneticGivenNameKey) ? phoneticGivenName : ""
    }

    var safePhoneticFamilyName: String {
        isKeyAvailable(CNContactPhoneticFamilyNameKey) ? phoneticFamilyName : ""
    }

    var safePhoneticOrganizationName: String {
        isKeyAvailable(CNContactPhoneticOrganizationNameKey) ? phoneticOrganizationName : ""
    }

    var stableIdentifier: String {
        if identifier.isEmpty == false {
            return identifier
        }

        let displayName = [safeFamilyName, safeGivenName].joined()
        let phones = isKeyAvailable(CNContactPhoneNumbersKey)
            ? phoneNumbers.map(\.value.stringValue).joined(separator: ",")
            : ""
        let emails = isKeyAvailable(CNContactEmailAddressesKey)
            ? emailAddresses.map { $0.value as String }.joined(separator: ",")
            : ""
        return [displayName, safeOrganizationName, phones, emails].joined(separator: "|")
    }

    var hasAvatarImage: Bool {
        if isKeyAvailable(CNContactImageDataAvailableKey), imageDataAvailable {
            return true
        }
        if isKeyAvailable(CNContactThumbnailImageDataKey),
           let thumbnailData = thumbnailImageData,
           thumbnailData.isEmpty == false {
            return true
        }
        if isKeyAvailable(CNContactImageDataKey),
           let fullImageData = imageData,
           fullImageData.isEmpty == false {
            return true
        }
        return false
    }

    func makeMutableCopy() -> CNMutableContact {
        guard let mutable = mutableCopy() as? CNMutableContact else {
            preconditionFailure("CNContact.mutableCopy() must produce CNMutableContact")
        }
        return mutable
    }
}

extension CNGroup {
    func makeMutableCopy() -> CNMutableGroup {
        guard let mutable = mutableCopy() as? CNMutableGroup else {
            preconditionFailure("CNGroup.mutableCopy() must produce CNMutableGroup")
        }
        return mutable
    }
}

struct ContactResult: Identifiable, Equatable, Hashable {
    let id: String
    let name: String
    var pinyin: String
    let contact: CNContact
    var company: String
    var companyPinyin: String

    var contactIdentifier: String {
        id
    }

    static func == (lhs: ContactResult, rhs: ContactResult) -> Bool {
        lhs.id == rhs.id &&
        lhs.name == rhs.name &&
        lhs.pinyin == rhs.pinyin &&
        lhs.company == rhs.company &&
        lhs.companyPinyin == rhs.companyPinyin
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
        hasher.combine(name)
        hasher.combine(pinyin)
        hasher.combine(company)
        hasher.combine(companyPinyin)
    }

    init(from contact: CNContact) {
        self.id = contact.stableIdentifier
        self.name = "\(contact.safeFamilyName)\(contact.safeGivenName)"
        self.pinyin = "\(contact.safePhoneticFamilyName) \(contact.safePhoneticGivenName)".trimmingCharacters(in: .whitespaces)
        self.contact = contact
        self.company = contact.safeOrganizationName
        self.companyPinyin = contact.safePhoneticOrganizationName
    }

    func matchesSearchQuery(_ query: String) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return true }
        return name.localizedStandardContains(trimmed) ||
            pinyin.localizedStandardContains(trimmed) ||
            company.localizedStandardContains(trimmed) ||
            companyPinyin.localizedStandardContains(trimmed)
    }
}
