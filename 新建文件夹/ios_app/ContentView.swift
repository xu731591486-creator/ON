import SwiftUI

enum PowerAction: String, Identifiable {
    case shutdown = "shutdown"
    case restart = "restart"
    case sleep = "sleep"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .shutdown: return "确认关机"
        case .restart: return "确认重启"
        case .sleep: return "确认睡眠"
        }
    }

    var message: String {
        switch self {
        case .shutdown: return "电脑将在几秒后关闭，请确认未保存的工作已处理。"
        case .restart: return "电脑将在几秒后重启。"
        case .sleep: return "电脑将立即进入睡眠状态。"
        }
    }
}

struct ContentView: View {
    @AppStorage("pc_ip") private var pcIP = "192.168.1.100"
    @AppStorage("pc_port") private var pcPort = "8899"
    @AppStorage("auth_token") private var authToken = "change_me_123"

    @State private var statusMessage = "等待连接测试"
    @State private var isLoading = false
    @State private var pendingAction: PowerAction?

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("电脑连接配置")) {
                    HStack {
                        Text("局域网 IP")
                        Spacer()
                        TextField("192.168.1.100", text: $pcIP)
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.decimalPad)
                    }
                    HStack {
                        Text("端口")
                        Spacer()
                        TextField("8899", text: $pcPort)
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.numberPad)
                    }
                    HStack {
                        Text("安全密钥")
                        Spacer()
                        SecureField("Token", text: $authToken)
                            .multilineTextAlignment(.trailing)
                    }

                    Button(action: testConnection) {
                        HStack {
                            Image(systemName: "network")
                            Text("测试连接")
                            Spacer()
                            if isLoading {
                                ProgressView()
                            }
                        }
                    }
                    .disabled(isLoading)
                }

                Section(header: Text("电源控制")) {
                    Button(action: { pendingAction = .shutdown }) {
                        Label("一键关机", systemImage: "power")
                            .foregroundColor(.red)
                    }
                    .disabled(isLoading)

                    Button(action: { pendingAction = .restart }) {
                        Label("重启电脑", systemImage: "arrow.clockwise")
                            .foregroundColor(.orange)
                    }
                    .disabled(isLoading)

                    Button(action: { pendingAction = .sleep }) {
                        Label("电脑睡眠", systemImage: "moon.zzz")
                            .foregroundColor(.blue)
                    }
                    .disabled(isLoading)

                    Button(action: { sendPost(path: "/cancel") }) {
                        Label("取消关机计划 (Windows)", systemImage: "xmark.circle")
                            .foregroundColor(.secondary)
                    }
                    .disabled(isLoading)
                }

                Section(header: Text("执行状态")) {
                    Text(statusMessage)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("远程关机")
            .alert(item: $pendingAction) { action in
                Alert(
                    title: Text(action.title),
                    message: Text(action.message),
                    primaryButton: .destructive(Text("确认执行")) {
                        sendPost(path: "/\(action.rawValue)")
                    },
                    secondaryButton: .cancel(Text("取消"))
                )
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func makeRequest(path: String, method: String) -> URLRequest? {
        let cleanIP = pcIP.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPort = pcPort.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: "http://\(cleanIP):\(cleanPort)\(path)") else {
            statusMessage = "IP 或端口格式无效"
            return nil
        }
        var request = URLRequest(url: url, timeoutInterval: 5)
        request.httpMethod = method
        request.setValue(authToken, forHTTPHeaderField: "X-Auth-Token")
        return request
    }

    private func testConnection() {
        guard let request = makeRequest(path: "/ping", method: "GET") else { return }
        isLoading = true
        statusMessage = "正在连接..."

        URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async {
                isLoading = false
                if let error = error {
                    statusMessage = "连接失败: \(error.localizedDescription)"
                    return
                }
                guard let http = response as? HTTPURLResponse else {
                    statusMessage = "无效响应"
                    return
                }
                if http.statusCode == 200,
                   let data = data,
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    let host = json["hostname"] as? String ?? "未知主机"
                    let osName = json["os"] as? String ?? "未知系统"
                    statusMessage = "已连接: \(host) (\(osName))"
                } else {
                    statusMessage = "连接被拒绝 (HTTP \(http.statusCode))，请检查密钥"
                }
            }
        }.resume()
    }

    private func sendPost(path: String) {
        guard let request = makeRequest(path: path, method: "POST") else { return }
        isLoading = true
        statusMessage = "正在发送指令..."

        URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async {
                isLoading = false
                if let error = error {
                    statusMessage = "发送失败: \(error.localizedDescription)"
                    return
                }
                guard let http = response as? HTTPURLResponse else {
                    statusMessage = "无效响应"
                    return
                }
                if http.statusCode == 200,
                   let data = data,
                   let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let msg = json["message"] as? String {
                    statusMessage = msg
                } else {
                    statusMessage = "指令执行失败 (HTTP \(http.statusCode))"
                }
            }
        }.resume()
    }
}
