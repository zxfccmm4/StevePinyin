import AppIntents
import CoreSpotlight
import Foundation

struct AvatarPackageEntity: AppEntity, IndexedEntity, OwnershipProvidingEntity, Identifiable {
    let id: String
    let name: String
    let packageDescription: String
    let iconCount: Int

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "intent_avatar_package_type_name")
    static var defaultQuery = AvatarPackageEntityQuery()

    var ownership: EntityOwnership {
        .unknown
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: LocalizedStringResource(stringLiteral: name),
            subtitle: LocalizedStringResource(
                stringLiteral: String(format: String(localized: "intent_avatar_package_icon_count"), iconCount)
            )
        )
    }

    var attributeSet: CSSearchableItemAttributeSet {
        let attributes = defaultAttributeSet
        attributes.title = name
        attributes.contentDescription = packageDescription.isEmpty
            ? String(format: String(localized: "intent_avatar_package_contact_avatars_count"), iconCount)
            : String(format: String(localized: "intent_avatar_package_description_with_count"), packageDescription, iconCount)
        attributes.keywords = [
            String(localized: "intent_keyword_avatar"),
            String(localized: "intent_keyword_contacts"),
            "StevePinyin",
            name
        ]
        return attributes
    }

    init(package: AvatarPackage) {
        id = package.id
        name = package.name
        packageDescription = package.description
        iconCount = package.icons.count
    }
}

struct AvatarPackageEntityQuery: EntityQuery, EntityStringQuery, EnumerableEntityQuery {
    private let service = AvatarPackageService()

    func allEntities() async throws -> [AvatarPackageEntity] {
        await service.loadSavedPackages()
            .map(AvatarPackageEntity.init(package:))
    }

    func entities(for identifiers: [AvatarPackageEntity.ID]) async throws -> [AvatarPackageEntity] {
        let identifierSet = Set(identifiers)
        return await service.loadSavedPackages()
            .filter { identifierSet.contains($0.id) }
            .map(AvatarPackageEntity.init(package:))
    }

    func entities(matching string: String) async throws -> [AvatarPackageEntity] {
        let query = string.trimmingCharacters(in: .whitespacesAndNewlines)
        let packages = await service.loadSavedPackages()

        guard query.isEmpty == false else {
            return packages.map(AvatarPackageEntity.init(package:))
        }

        return packages
            .filter { package in
                package.name.localizedStandardContains(query) ||
                    package.description.localizedStandardContains(query)
            }
            .map(AvatarPackageEntity.init(package:))
    }

    func suggestedEntities() async throws -> [AvatarPackageEntity] {
        await service.loadSavedPackages()
            .prefix(12)
            .map(AvatarPackageEntity.init(package:))
    }

    func defaultResult() async -> AvatarPackageEntity? {
        await service.loadSavedPackages()
            .first(where: { $0.icons.isEmpty == false })
            .map(AvatarPackageEntity.init(package:))
    }
}
