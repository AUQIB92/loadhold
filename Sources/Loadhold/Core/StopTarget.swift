import Foundation

enum StopMode: String, Sendable {
    case pause = "Pause"
    case resume = "Resume"
    case graceful = "Stop"
    case force = "Force stop"
}

enum StopTarget: Identifiable, Equatable {
    case agent(AgentHealth)
    case project(ProjectSummary)
    case port(PortInfo)
    case process(ProcessSample)

    var id: String {
        switch self {
        case .agent(let a): "agent-\(a.pid)"
        case .project(let p): "project-\(p.name)"
        case .port(let p): "port-\(p.port)-\(p.pid)"
        case .process(let p): "process-\(p.pid)"
        }
    }

    var title: String {
        switch self {
        case .agent(let a): "\(a.agent) session"
        case .project(let p): p.name
        case .port(let p): "Port \(p.port)"
        case .process(let p): p.name
        }
    }

    var subtitle: String {
        switch self {
        case .agent(let a): "\(a.project ?? "No project") · PID \(a.pid)"
        case .project(let p): "\(p.processCount) processes · \(p.ports.count) ports"
        case .port(let p): "\(p.process)\(p.project.map { " · \($0)" } ?? "")"
        case .process(let p): "PID \(p.pid) · no live parent"
        }
    }
}
