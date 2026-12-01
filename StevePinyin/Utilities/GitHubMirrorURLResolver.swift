import Foundation

/// Generates ordered candidate URLs for GitHub raw / jsDelivr hosted assets so users in restricted
/// networks automatically fall back across mirrors when TLS handshakes fail.
enum GitHubMirrorURLResolver {
    static func candidateURLs(for url: URL) -> [URL] {
        var candidates: [URL] = [url]

        if let parts = parseGitHubRawURL(url) {
            let encodedPath = encodePathSegments(parts.path)
            appendUnique("https://cdn.jsdelivr.net/gh/\(parts.owner)/\(parts.repo)@\(parts.branch)/\(encodedPath)", to: &candidates)
            appendUnique("https://fastly.jsdelivr.net/gh/\(parts.owner)/\(parts.repo)@\(parts.branch)/\(encodedPath)", to: &candidates)
        } else if let parts = parseJSDelivrGitHubURL(url) {
            let encodedPath = encodePathSegments(parts.path)
            appendUnique("https://cdn.jsdelivr.net/gh/\(parts.owner)/\(parts.repo)@\(parts.branch)/\(encodedPath)", to: &candidates)
            appendUnique("https://fastly.jsdelivr.net/gh/\(parts.owner)/\(parts.repo)@\(parts.branch)/\(encodedPath)", to: &candidates)
            appendUnique("https://raw.githubusercontent.com/\(parts.owner)/\(parts.repo)/refs/heads/\(parts.branch)/\(encodedPath)", to: &candidates)
        }

        return candidates
    }

    private struct GitHubAssetParts {
        let owner: String
        let repo: String
        let branch: String
        let path: String
    }

    private static func parseGitHubRawURL(_ url: URL) -> GitHubAssetParts? {
        guard url.host?.lowercased() == "raw.githubusercontent.com" else {
            return nil
        }
        let segments = url.pathComponents.filter { $0 != "/" }
        guard segments.count >= 4 else { return nil }

        let owner = segments[0]
        let repo = segments[1]

        // Format A: /owner/repo/refs/heads/branch/path...
        if segments.count >= 6, segments[2] == "refs", segments[3] == "heads" {
            let branch = segments[4]
            let path = segments.dropFirst(5).joined(separator: "/")
            guard !path.isEmpty else { return nil }
            return GitHubAssetParts(owner: owner, repo: repo, branch: branch, path: path)
        }

        // Format B: /owner/repo/branch/path...
        let branch = segments[2]
        let path = segments.dropFirst(3).joined(separator: "/")
        guard !path.isEmpty else { return nil }
        return GitHubAssetParts(owner: owner, repo: repo, branch: branch, path: path)
    }

    private static func parseJSDelivrGitHubURL(_ url: URL) -> GitHubAssetParts? {
        guard let host = url.host?.lowercased(),
              host == "cdn.jsdelivr.net" || host == "fastly.jsdelivr.net" else {
            return nil
        }
        let segments = url.pathComponents.filter { $0 != "/" }
        // /gh/owner/repo@branch/path...
        guard segments.count >= 4, segments[0] == "gh" else { return nil }
        let owner = segments[1]
        let repoAndBranch = segments[2].split(separator: "@", maxSplits: 1).map(String.init)
        guard repoAndBranch.count == 2, !repoAndBranch[0].isEmpty, !repoAndBranch[1].isEmpty else {
            return nil
        }
        let path = segments.dropFirst(3).joined(separator: "/")
        guard !path.isEmpty else { return nil }
        return GitHubAssetParts(owner: owner, repo: repoAndBranch[0], branch: repoAndBranch[1], path: path)
    }

    private static func encodePathSegments(_ path: String) -> String {
        path.split(separator: "/")
            .map { segment in
                String(segment).addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? String(segment)
            }
            .joined(separator: "/")
    }

    private static func appendUnique(_ string: String, to candidates: inout [URL]) {
        guard let url = URL(string: string),
              candidates.contains(url) == false else {
            return
        }
        candidates.append(url)
    }
}
