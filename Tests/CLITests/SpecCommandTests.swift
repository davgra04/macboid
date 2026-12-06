import XCTest
@testable import CLI

final class SpecCommandTests: XCTestCase {
    func testUnpublishedFeatureCommandsAreAbsentFromTheSpec() throws {
        let commands = try XCTUnwrap(specPayload()["commands"] as? [[String: Any]])
        let roots = Set(commands.compactMap { ($0["path"] as? [String])?.first })
        for root in [
            "ask", "calendar", "cards", "export", "llm", "meetings", "prompts",
            "quick-prompts", "retranscribe", "search", "search-reindex", "transcribe",
            "transcript", "transforms", "voice-control",
        ] {
            XCTAssertFalse(roots.contains(root), root)
        }
    }

    func testSpecDocumentsVocabularyImportPolicies() throws {
        let commands = try XCTUnwrap(specPayload()["commands"] as? [[String: Any]])
        let command = try XCTUnwrap(commands.first { ($0["path"] as? [String]) == ["vocab", "import"] })
        let options = try XCTUnwrap(command["options"] as? [[String: Any]])
        let policy = try XCTUnwrap(options.first { ($0["name"] as? String) == "--policy" })
        XCTAssertEqual(policy["valueName"] as? String, "skip|replace|replace-all")
        XCTAssertTrue((policy["summary"] as? String)?.contains("reset manual vocabulary") == true)
    }

    func testSpecCommandIsRegisteredAtTopLevel() {
        XCTAssertTrue(
            CLI.configuration.subcommands.contains { $0 == SpecCommand.self },
            "spec must be available from macparakeet-cli"
        )
    }

    func testSpecJSONDocumentsCLIJSONConventions() throws {
        let payload = try specPayload()
        let conventions = try XCTUnwrap(payload["conventions"] as? [String: Any])

        XCTAssertEqual(conventions["jsonDateFormat"] as? String, "iso8601")
        XCTAssertEqual(conventions["stdout"] as? String, "Machine-readable payloads are written to stdout.")
        XCTAssertEqual(conventions["stderr"] as? String, "Human progress/status messages are written to stderr.")

        let failureEnvelope = try XCTUnwrap(conventions["failureEnvelope"] as? [String: Any])
        XCTAssertEqual(
            Set(try XCTUnwrap(failureEnvelope["fields"] as? [String])),
            [
                "ok",
                "error",
                "errorType",
                "fix",
                "meta",
            ])
        XCTAssertEqual(failureEnvelope["okValueOnFailure"] as? Bool, false)
        XCTAssertEqual(failureEnvelope["appliesAfterArgumentParsing"] as? Bool, true)
    }

    func testSpecJSONDocumentsPublicExitCodes() throws {
        let payload = try specPayload()
        let conventions = try XCTUnwrap(payload["conventions"] as? [String: Any])
        let exitCodes = try XCTUnwrap(conventions["exitCodes"] as? [[String: Any]])
        let meaningsByCode = Dictionary(
            uniqueKeysWithValues: exitCodes.compactMap { entry -> (Int, String)? in
                guard let code = entry["code"] as? Int,
                    let meaning = entry["meaning"] as? String
                else {
                    return nil
                }
                return (code, meaning)
            })

        XCTAssertEqual(Set(meaningsByCode.keys), [0, 1, 2, 130])
        XCTAssertEqual(meaningsByCode[0], "success")
        XCTAssertEqual(meaningsByCode[1], "runtime failure after work was attempted")
        XCTAssertEqual(meaningsByCode[2], "validation or invocation misuse")
        XCTAssertEqual(meaningsByCode[130], "interrupted by SIGINT")
    }

    func testSpecCatalogDocumentsRegisteredAgentFacingRoots() throws {
        let payload = try specPayload()
        let commands = try XCTUnwrap(payload["commands"] as? [[String: Any]])
        let paths = try commands.map { command in
            try XCTUnwrap(command["path"] as? [String])
        }
        let registeredTopLevelCommands = Set(
            CLI.configuration.subcommands.compactMap {
                $0.configuration.commandName
            })
        let documentedTopLevelCommands = Set(paths.compactMap(\.first))

        XCTAssertEqual(
            documentedTopLevelCommands,
            CLI.publishedCommandRoots,
            "The spec catalog is a curated agent-facing surface; update this expectation when that surface changes."
        )
        for path in paths {
            let topLevel = try XCTUnwrap(path.first)
            XCTAssertTrue(
                registeredTopLevelCommands.contains(topLevel),
                "\(path.joined(separator: " ")) documents a top-level command that is not registered."
            )
        }
    }

    /// Every documented spec path must resolve in the real ArgumentParser tree.
    /// The catalog in `SpecCommand` is hand-maintained and duplicates the command
    /// tree, so a renamed or removed subcommand could otherwise keep being
    /// advertised to agents while no longer existing. Resolving each path with
    /// `--help` short-circuits before any work runs: a known path throws a help
    /// request (exit `0`); an unknown subcommand throws a parse error (exit `2`).
    func testEveryDocumentedSpecPathResolvesInTheCommandTree() throws {
        let payload = try specPayload()
        let commands = try XCTUnwrap(payload["commands"] as? [[String: Any]])
        let paths = try commands.map { try XCTUnwrap($0["path"] as? [String]) }
        XCTAssertFalse(paths.isEmpty, "spec catalog should document at least one command")

        for path in paths {
            do {
                _ = try CLI.parseAsRoot(path + ["--help"])
                // Parsed without throwing: the path resolved and had no required
                // arguments to complain about. Still a valid resolution.
            } catch {
                XCTAssertTrue(
                    CLI.exitCode(for: error).isSuccess,
                    """
                    Spec catalog documents '\(path.joined(separator: " "))' but it \
                    does not resolve in the real command tree: \
                    \(CLI.fullMessage(for: error))
                    """
                )
            }
        }
    }

    func testSpecCatalogDocumentsAgentAutomationFamilies() throws {
        let payload = try specPayload()
        let commands = try XCTUnwrap(payload["commands"] as? [[String: Any]])
        let paths = try commands.map { command in
            try XCTUnwrap(command["path"] as? [String])
        }

        for path in [
            ["vocab", "process"],
            ["vocab", "words", "add"],
            ["vocab", "words", "set"],
            ["vocab", "snippets", "edit"],
            ["vocab", "import"],
            ["history", "favorite"],
            ["history", "rename"],
            ["history", "delete-meeting-audio"],
            ["stats"],
        ] {
            XCTAssertTrue(paths.contains(path), "\(path.joined(separator: " ")) missing from spec catalog")
        }

        let deleteMeetingAudio = try XCTUnwrap(
            commands.first { ($0["path"] as? [String]) == ["history", "delete-meeting-audio"] })
        XCTAssertTrue(
            (deleteMeetingAudio["summary"] as? String)?.contains("re-transcription or speaker detection/backfill")
                == true)
    }

    func testSpecDocumentsAllConfigKeys() throws {
        let payload = try specPayload()
        let configKeys = try XCTUnwrap(payload["configKeys"] as? [[String: Any]])
        let keys = configKeys.compactMap { $0["key"] as? String }
        XCTAssertEqual(keys, ConfigCommand.supportedKeys)

        let speechEngine = try XCTUnwrap(configKeys.first { ($0["key"] as? String) == "speech-engine" })
        XCTAssertEqual(
            speechEngine["allowedValues"] as? [String],
            ["parakeet", "nemotron", "whisper", "cohere"]
        )

        let cohereLanguage = try XCTUnwrap(configKeys.first { ($0["key"] as? String) == "cohere-language" })
        let cohereValues = try XCTUnwrap(cohereLanguage["allowedValues"] as? [String])
        XCTAssertTrue(cohereValues.contains("en"))
        XCTAssertTrue(cohereValues.contains("ja"))

        let nemotronLanguage = try XCTUnwrap(configKeys.first { ($0["key"] as? String) == "nemotron-language" })
        XCTAssertNil(nemotronLanguage["allowedValues"] as? [String])

        let whisperLanguage = try XCTUnwrap(configKeys.first { ($0["key"] as? String) == "whisper-language" })
        XCTAssertNil(whisperLanguage["allowedValues"] as? [String])

        let meetingAudioRetention = try XCTUnwrap(
            configKeys.first { ($0["key"] as? String) == "meeting-audio-retention" })
        XCTAssertNil(meetingAudioRetention["allowedValues"] as? [String])

        let voiceReturnTriggers = try XCTUnwrap(configKeys.first { ($0["key"] as? String) == "voice-return-triggers" })
        XCTAssertEqual(voiceReturnTriggers["valueSyntax"] as? String, "phrase[|phrase...]")
        XCTAssertNil(voiceReturnTriggers["allowedValues"] as? [String])

        XCTAssertNil(
            configKeys.first { ($0["key"] as? String) == "prefer-built-in-mic-bluetooth-output" }
        )

        let meetingSpeakerDetection = try XCTUnwrap(
            configKeys.first { ($0["key"] as? String) == "meeting-speaker-detection" })
        XCTAssertEqual(meetingSpeakerDetection["allowedValues"] as? [String], ["on", "off"])

        let customVocabularyBoosting = try XCTUnwrap(
            configKeys.first { ($0["key"] as? String) == "custom-vocabulary-boosting" })
        XCTAssertEqual(customVocabularyBoosting["allowedValues"] as? [String], ["on", "off"])

        let timeout = try XCTUnwrap(configKeys.first { ($0["key"] as? String) == "meeting-hook-timeout" })
        XCTAssertEqual(timeout["valueSyntax"] as? String, "seconds 1-300")
    }

    func testSpecDocumentsConfigAndModelsCommands() throws {
        let payload = try specPayload()
        let commands = try XCTUnwrap(payload["commands"] as? [[String: Any]])

        let configSet = try XCTUnwrap(commands.first { ($0["path"] as? [String]) == ["config", "set"] })
        XCTAssertEqual(configSet["readOnly"] as? Bool, false)

        let modelsDelete = try XCTUnwrap(commands.first { ($0["path"] as? [String]) == ["models", "delete"] })
        XCTAssertEqual(modelsDelete["readOnly"] as? Bool, false)
        XCTAssertEqual(modelsDelete["jsonMode"] as? String, "--json")
        let options = try XCTUnwrap(modelsDelete["options"] as? [[String: Any]])
        XCTAssertTrue(options.contains { ($0["name"] as? String) == "--force" })

        let modelsClear = try XCTUnwrap(commands.first { ($0["path"] as? [String]) == ["models", "clear"] })
        XCTAssertEqual(modelsClear["jsonMode"] as? String, "--json")

        let health = try XCTUnwrap(commands.first { ($0["path"] as? [String]) == ["health"] })
        XCTAssertEqual(health["readOnly"] as? Bool, false)
        let healthOptions = try XCTUnwrap(health["options"] as? [[String: Any]])
        XCTAssertTrue(healthOptions.contains { ($0["name"] as? String) == "--repair-attempts" })
    }

    func testSpecDocumentsJSONForDestructiveMutators() throws {
        let payload = try specPayload()
        let commands = try XCTUnwrap(payload["commands"] as? [[String: Any]])

        for path in [
            ["history", "delete-dictation"],
            ["history", "delete-transcription"],
            ["history", "delete-meeting-audio"],
            ["history", "clear-meeting-audio"],
            ["models", "delete"],
            ["models", "clear"],
            ["vocab", "words", "delete"],
            ["vocab", "snippets", "delete"],
        ] {
            let command = try XCTUnwrap(commands.first { ($0["path"] as? [String]) == path })
            XCTAssertEqual(command["readOnly"] as? Bool, false)
            XCTAssertEqual(command["jsonMode"] as? String, "--json")
        }
    }

    private func specPayload() throws -> [String: Any] {
        let command = try SpecCommand.parse(["--json"])
        let output = try captureStandardOutput {
            try command.run()
        }
        return try XCTUnwrap(
            JSONSerialization.jsonObject(with: Data(output.utf8)) as? [String: Any]
        )
    }
}
