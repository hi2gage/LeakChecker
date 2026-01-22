import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxMacros

/// Expression macro that expands `#track(expression)` to `assertNoLeak(expression)`
/// and `#track(expression, expectLeak: true)` to `assertNoLeak(expression, expectLeak: true)`
public struct TrackMacro: ExpressionMacro {
    public static func expansion(
        of node: some FreestandingMacroExpansionSyntax,
        in context: some MacroExpansionContext
    ) -> ExprSyntax {
        let arguments = node.arguments

        guard let firstArg = arguments.first?.expression else {
            fatalError("#track requires an argument")
        }

        // Check if expectLeak parameter is provided
        let expectLeakArg = arguments.dropFirst().first { arg in
            arg.label?.text == "expectLeak"
        }

        if let expectLeak = expectLeakArg?.expression {
            return "assertNoLeak(\(firstArg), expectLeak: \(expectLeak))"
        } else {
            return "assertNoLeak(\(firstArg))"
        }
    }
}

@main
struct LeakCheckerMacrosPlugin: CompilerPlugin {
    let providingMacros: [Macro.Type] = [
        TrackMacro.self,
    ]
}
