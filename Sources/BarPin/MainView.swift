import SwiftUI
import BarPinCore
import UniformTypeIdentifiers

private let barAccent = Color(red: 0.04, green: 0.48, blue: 0.48)

struct MainView: View {
    @ObservedObject var model: Model
    @Environment(\.colorScheme) var scheme

    var body: some View {
        VStack(spacing: 0) {
            header
            toolbar
            if model.filtered.isEmpty {
                placeholder
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(model.filtered) { app in
                            appRow(app)
                            if app.id != model.filtered.last?.id { Divider().padding(.leading, 68) }
                        }
                    }
                    .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.primary.opacity(0.08)))
                    .padding(.horizontal, 22)
                }
            }
            footer
        }
        .frame(minWidth: 584, idealWidth: 640, minHeight: 400, idealHeight: 462)
        .background(Color(nsColor: .windowBackgroundColor))
        .overlay {
            if model.targeted {
                RoundedRectangle(cornerRadius: 18).fill(barAccent.opacity(0.1))
                    .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(barAccent, lineWidth: 3)).padding(6)
                    .allowsHitTesting(false)
            }
        }
        .dropDestination(for: URL.self) { urls, _ in
            guard !urls.isEmpty else { return false }
            model.add(urls)
            return true
        } isTargeted: { model.targeted = $0 }
        .alert(tr("请检查应用设置", "Check app settings"), isPresented: Binding(
            get: { model.error != nil }, set: { if !$0 { model.error = nil } }
        )) { Button(tr("好", "OK")) { model.error = nil } } message: { Text(model.error ?? "") }
        .alert(tr("移出列表？", "Remove from list?"), isPresented: Binding(
            get: { model.removing != nil }, set: { if !$0 { model.removing = nil } }
        ), presenting: model.removing) { app in
            Button(tr("仅移出列表", "Remove only")) { model.forget(app) }
            Button(tr("取消", "Cancel"), role: .cancel) {}
        } message: { app in
            Text(tr("「\(app.name)」的规则会保留。若想取消规则，请先选择「跟随系统」。",
                    "The rule for \(app.name) will stay in effect. To clear it, select System first."))
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 60, height: 60)
            VStack(alignment: .leading, spacing: 5) {
                Text(tr("全屏菜单栏", "Full-screen menu bar")).font(.system(size: 22, weight: .bold))
                HStack(spacing: 5) {
                    Image(systemName: "menubar.rectangle")
                    Text(tr("系统默认", "System default"))
                    Text(model.global.label).fontWeight(.semibold)
                }.foregroundStyle(.secondary)
            }
            Spacer()
            Button(action: model.choose) {
                Label(tr("添加应用", "Add apps"), systemImage: "plus")
                    .font(.system(size: 13, weight: .semibold)).padding(.horizontal, 7).padding(.vertical, 3)
            }.buttonStyle(.borderedProminent).tint(barAccent).controlSize(.large).keyboardShortcut("o")
        }.padding(.horizontal, 22).padding(.top, 8).padding(.bottom, 18)
    }

    private var toolbar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 7) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField(tr("搜索应用或标识符", "Search apps or bundle IDs"), text: $model.search)
                    .textFieldStyle(.plain)
                if !model.search.isEmpty {
                    Button { model.search = "" } label: { Image(systemName: "xmark.circle.fill") }
                        .buttonStyle(.plain).foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 11).frame(height: 32)
            .background(.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 9))
            Menu {
                if model.running.isEmpty { Text(tr("暂无可添加的应用", "No other running apps")) }
                ForEach(model.running, id: \.self) { url in
                    Button(url.deletingPathExtension().lastPathComponent) { model.add([url]) }
                }
            } label: {
                Label(tr("添加运行中的应用", "Add running app"), systemImage: "square.stack.3d.up")
            }.fixedSize().controlSize(.large)
        }.padding(.horizontal, 22).padding(.bottom, 12)
    }

    private var placeholder: some View {
        VStack(spacing: 10) {
            Image(systemName: model.entries.isEmpty ? "plus.app" : "magnifyingglass")
                .font(.system(size: 36, weight: .light)).foregroundStyle(barAccent)
            Text(model.entries.isEmpty ? tr("拖入应用，设置全屏规则", "Drop apps here to get started")
                 : tr("没有匹配的应用", "No matching apps")).font(.headline)
            if model.entries.isEmpty {
                Text(tr("也可以点击「添加应用」一次选择多个应用。", "Or use Add apps to select several at once."))
                    .foregroundStyle(.secondary)
            } else { Button(tr("清除搜索", "Clear search")) { model.search = "" } }
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.primary.opacity(0.025), in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.secondary.opacity(0.35),
                     style: StrokeStyle(lineWidth: 1, dash: [5, 4]))).padding(.horizontal, 22)
    }

    private func appRow(_ app: Entry) -> some View {
        HStack(spacing: 12) {
            Image(nsImage: app.icon).resizable().aspectRatio(contentMode: .fit).frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: 4) {
                Text(app.name).font(.system(size: 14, weight: .semibold)).lineLimit(1).truncationMode(.middle)
                if app.url == nil {
                    Text(tr("未找到应用", "App not found")).foregroundStyle(.secondary).font(.caption)
                } else if app.pending {
                    Label(tr("请退出并重新打开", "Quit and reopen app"), systemImage: "arrow.clockwise")
                        .font(.caption).foregroundStyle(scheme == .dark ? Color.orange : Color.brown)
                } else {
                    Text(app.id.value).font(.caption).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
                }
            }.help(app.id.value)
            Spacer(minLength: 0)
            if let rule = app.rule {
                Picker(app.name, selection: Binding(get: { rule }, set: { model.change(app, to: $0) })) {
                    ForEach(Rule.allCases, id: \.self) { item in Text(item.label).tag(item) }
                }.labelsHidden().pickerStyle(.segmented).frame(width: 258).tint(barAccent)
            } else {
                Label(tr("无法读取偏好设置", "Cannot read preference"), systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
            }
            Menu {
                if let url = app.url {
                    Button(tr("在访达中显示", "Show in Finder")) {
                        NSWorkspace.shared.activateFileViewerSelecting([url])
                    }
                }
                Button(tr("从列表移除", "Remove from list")) {
                    if app.rule == .system { model.forget(app) } else { model.removing = app }
                }
            } label: { Image(systemName: "ellipsis.circle").font(.title3) }
                .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                .accessibilityLabel(tr("更多选项", "More options") + " " + app.name)
        }.padding(.horizontal, 16).frame(height: 66).contentShape(Rectangle())
    }

    private var footer: some View {
        HStack(spacing: 7) {
            Image(systemName: "info.circle")
            Text(tr("更改后请重开对应应用。退出 BarPin 后规则仍会保留。",
                    "Reopen changed apps. Rules persist after quitting BarPin."))
                .font(.system(size: 12))
            Spacer()
            Button { model.refresh() } label: { Image(systemName: "arrow.clockwise") }
                .buttonStyle(.plain).help(tr("刷新", "Refresh")).keyboardShortcut("r")
            Menu {
                Button(tr("关于 BarPin", "About BarPin")) { NSApp.orderFrontStandardAboutPanel(nil) }
                Divider()
                Button(tr("退出 BarPin", "Quit BarPin")) { NSApp.terminate(nil) }.keyboardShortcut("q")
            } label: { Image(systemName: "gearshape").font(.system(size: 15)) }
                .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().padding(.leading, 8)
                .accessibilityLabel(tr("设置", "Settings"))
        }.foregroundStyle(.secondary).padding(.horizontal, 24).frame(height: 52)
    }
}
