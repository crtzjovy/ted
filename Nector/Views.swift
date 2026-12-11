struct LearnView: View {
    @EnvironmentObject var s: Store
    @State private var mode = 0
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("", selection: $mode) {
                    Text("Lessons").tag(0)
                    Text("Practical").tag(1)
                }.pickerStyle(.segmented).padding([.horizontal, .top])
                if mode == 0 {
                    List(AppData.lessons) { l in
                        NavigationLink(destination: LessonView(lesson: l)) {
                            HStack {
                                if s.done.contains(l.id) { Image(systemName: "checkmark.circle.fill").foregroundColor(.green) }
                                Text(l.t)
                            }
                        }
                    }
                } else {
                    List {
                        Section(footer: Text("Do each task in the Calculator or Trade tab with virtual money.")) {
                            ForEach(AppData.practical) { p in
                                NavigationLink(destination: PracticalView(p: p)) {
                                    HStack {
                                        Image(systemName: s.isComplete(p) ? "checkmark.circle.fill" : "circle")
                                            .foregroundColor(s.isComplete(p) ? .green : .secondary)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(p.t)
                                            Text("\(p.level) · \(p.mins) min · \(p.tab)").font(.caption).foregroundColor(.secondary)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }.navigationTitle("Nector").navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct PracticalView: View {
    @EnvironmentObject var s: Store
    let p: Practical
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("\(p.level) · about \(p.mins) minutes").font(.footnote).foregroundColor(.secondary)
                block("Goal") { Text(p.goal) }
                block("Steps") {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(p.steps.indices, id: \.self) { i in
                            HStack(alignment: .top) { Text("\(i + 1).").bold(); Text(p.steps[i]) }
                        }
                    }
                }
                block("Worked example") { Text(p.example) }
                Button { s.tab = p.tab == "Calculator" ? 2 : 3 } label: {
                    Text("Open the \(p.tab) tab").frame(maxWidth: .infinity)
                }.buttonStyle(.borderedProminent).tint(.green)
                block("Check yourself") {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(p.checks.indices, id: \.self) { i in
                            let k = "\(p.id).\(i)"
                            Button {
                                if s.checks.contains(k) { s.checks.remove(k) } else { s.checks.insert(k) }
                            } label: {
                                HStack(alignment: .top) {
                                    Image(systemName: s.checks.contains(k) ? "checkmark.square.fill" : "square")
                                        .foregroundColor(s.checks.contains(k) ? .green : .secondary)
                                    Text(p.checks[i]).multilineTextAlignment(.leading)
                                }
                            }.buttonStyle(.plain)
                        }
                    }
                }
                if s.isComplete(p) { Label("Practical lesson complete", systemImage: "checkmark.seal.fill").foregroundColor(.green) }
                Text("Practice account only. This is education, not financial advice.").font(.caption).foregroundColor(.secondary)
            }.padding()
        }.navigationTitle(p.t).navigationBarTitleDisplayMode(.inline)
    }

    private func block<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.headline)
            content().frame(maxWidth: .infinity, alignment: .leading).padding(12)
                .background(Color(.secondarySystemBackground)).cornerRadius(10)
        }
    }
}

struct LessonView: View {
    @EnvironmentObject var s: Store
    let lesson: Lesson
    var qs: [Question] { AppData.questions.filter { $0.l == lesson.id } }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(lesson.c)
                if !qs.isEmpty {
                    NavigationLink("Take Quiz for This Lesson") { QuizView(title: lesson.t, qs: qs, full: false) }
                        .buttonStyle(.borderedProminent)
                }
                Button(s.done.contains(lesson.id) ? "Mark as not read" : "Mark as read") {
                    if s.done.contains(lesson.id) { s.done.remove(lesson.id) } else { s.done.insert(lesson.id) }
                }.buttonStyle(.bordered)
            }.padding()
        }.navigationTitle(lesson.t).navigationBarTitleDisplayMode(.inline)
    }
}

struct QuizView: View {
    @EnvironmentObject var s: Store
    let title: String
    let qs: [Question]
    let full: Bool
    @State private var n = 0
    @State private var score = 0
    @State private var pick: Int? = nil

    func shade(_ i: Int, _ q: Question) -> Color {
        guard let p = pick else { return Color(.secondarySystemBackground) }
        if i == q.a { return Color.green.opacity(0.5) }
        return i == p ? Color.red.opacity(0.5) : Color(.secondarySystemBackground)
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if n >= qs.count {
                    Text("\(score) / \(qs.count)").font(.largeTitle.bold())
                    if full { Text("Best full test: \(s.best)%").foregroundColor(.secondary) }
                    Button("Retake") { n = 0; score = 0; pick = nil }.buttonStyle(.borderedProminent)
                } else {
                    let q = qs[n]
                    Text("Question \(n + 1) of \(qs.count)").foregroundColor(.secondary)
                    Text(q.q).font(.headline)
                    ForEach(q.o.indices, id: \.self) { i in
                        Button {
                            if pick == nil { pick = i; if i == q.a { score += 1 } }
                        } label: {
                            Text("\(["A", "B", "C", "D"][i]). \(q.o[i])")
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding().background(shade(i, q)).cornerRadius(10)
                        }.buttonStyle(.plain)
                    }
                    if pick != nil {
                        Button("Next") {
                            n += 1; pick = nil
                            if n >= qs.count && full { s.best = max(s.best, score * 100 / qs.count) }
                        }.buttonStyle(.borderedProminent)
                    }
                }
            }.padding()
        }.navigationTitle(title).navigationBarTitleDisplayMode(.inline)
    }
}
