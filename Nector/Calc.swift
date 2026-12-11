import SwiftUI

struct Instrument: Identifiable, Hashable {
    let id: String          // symbol, e.g. EURUSD
    let name: String
    let group: String
    let pip: Double         // price step counted as one pip (or point)
    let contract: Double    // units per 1.00 lot
    let price: Double       // approximate starting price, editable in the app
    let quoteUSD: Double    // value of 1 unit of the quote currency in USD
}

enum Markets {
    static let usd: [String: Double] = ["USD": 1, "EUR": 1.085, "GBP": 1.27, "JPY": 1.0 / 150, "CHF": 1.13,
                                        "AUD": 0.66, "CAD": 0.73, "NZD": 0.60]
    static let names: [String: String] = ["USD": "US Dollar", "EUR": "Euro", "GBP": "British Pound", "JPY": "Japanese Yen",
                                          "CHF": "Swiss Franc", "AUD": "Australian Dollar", "CAD": "Canadian Dollar",
                                          "NZD": "New Zealand Dollar"]

    static func fx(_ s: String, _ group: String) -> Instrument {
        let b = String(s.prefix(3)), q = String(s.suffix(3))
        return Instrument(id: s, name: "\(names[b] ?? b) / \(names[q] ?? q)", group: group,
                          pip: q == "JPY" ? 0.01 : 0.0001, contract: 100_000,
                          price: (usd[b] ?? 1) / (usd[q] ?? 1), quoteUSD: usd[q] ?? 1)
    }
    static func exotic(_ s: String, _ name: String, _ price: Double) -> Instrument {
        Instrument(id: s, name: name, group: "Exotic pairs", pip: 0.0001, contract: 100_000, price: price, quoteUSD: 1 / price)
    }
    static func other(_ s: String, _ name: String, _ group: String, _ pip: Double, _ contract: Double, _ price: Double) -> Instrument {
        Instrument(id: s, name: name, group: group, pip: pip, contract: contract, price: price, quoteUSD: 1)
    }

    static let majors = "EURUSD GBPUSD USDJPY USDCHF AUDUSD USDCAD NZDUSD".split(separator: " ").map { fx(String($0), "Major pairs") }
    static let minors = ("EURGBP EURJPY EURCHF EURAUD EURCAD EURNZD GBPJPY GBPCHF GBPAUD GBPCAD GBPNZD "
                         + "AUDJPY AUDNZD AUDCAD AUDCHF CADJPY CADCHF CHFJPY NZDJPY NZDCAD NZDCHF")
        .split(separator: " ").map { fx(String($0), "Minor pairs (crosses)") }
    static let exotics: [Instrument] = [
        exotic("USDZAR", "US Dollar / South African Rand", 18),
        exotic("USDMXN", "US Dollar / Mexican Peso", 17.5),
        exotic("USDTRY", "US Dollar / Turkish Lira", 35),
        exotic("USDSEK", "US Dollar / Swedish Krona", 10.5),
        exotic("USDNOK", "US Dollar / Norwegian Krone", 10.8),
        exotic("USDSGD", "US Dollar / Singapore Dollar", 1.34),
        exotic("USDPLN", "US Dollar / Polish Zloty", 4.0),
        exotic("USDHKD", "US Dollar / Hong Kong Dollar", 7.8),
        exotic("USDCNH", "US Dollar / Offshore Yuan", 7.2),
    ]
    static let metals: [Instrument] = [
        other("XAUUSD", "Gold (100 oz per lot)", "Gold and silver", 0.1, 100, 4000),
        other("XAGUSD", "Silver (5,000 oz per lot)", "Gold and silver", 0.01, 5000, 50),
    ]
    static let cfds: [Instrument] = [
        other("USOIL", "US Crude Oil (1,000 bbl per lot)", "Oil, indices, crypto", 0.01, 1000, 60),
        other("US30", "Dow Jones 30", "Oil, indices, crypto", 1, 1, 47000),
        other("US500", "S&P 500", "Oil, indices, crypto", 1, 1, 6800),
        other("NAS100", "Nasdaq 100", "Oil, indices, crypto", 1, 1, 25000),
        other("BTCUSD", "Bitcoin", "Oil, indices, crypto", 1, 1, 90000),
        other("ETHUSD", "Ethereum", "Oil, indices, crypto", 1, 1, 3000),
    ]
    static let all: [Instrument] = majors + minors + exotics + metals + cfds
    static let groups = ["Major pairs", "Minor pairs (crosses)", "Exotic pairs", "Gold and silver", "Oil, indices, crypto"]
    static func find(_ id: String) -> Instrument { all.first { $0.id == id } ?? all[0] }
}

struct CalcView: View {
    @State private var sel = "EURUSD"
    @State private var price = ""
    @State private var q2usd = ""
    @State private var pips = "20"
    @State private var lots = "0.10"
    @State private var balance = "10000"
    @State private var riskPct = "1"
    @State private var stop = "20"
    @State private var leverage = "100"

    private var ins: Instrument { Markets.find(sel) }
    private func num(_ s: String) -> Double { Double(s.replacingOccurrences(of: ",", with: ".")) ?? 0 }
    private func money(_ v: Double) -> String { "$" + String(format: "%.2f", v) }

    private var pipValue: Double { ins.pip * ins.contract * num(q2usd) }          // USD per pip per 1 lot
    private var profit: Double { pipValue * num(lots) * num(pips) }
    private var margin: Double {
        let lev = max(num(leverage), 1)
        return num(lots) * ins.contract * num(price) * num(q2usd) / lev
    }
    private var riskMoney: Double { num(balance) * num(riskPct) / 100 }
    private var sizeLots: Double {
        let d = num(stop) * pipValue
        return d > 0 ? riskMoney / d : 0
    }
    private var unit: String { ins.group == "Oil, indices, crypto" && ins.id != "USOIL" ? "points" : "pips" }

    private func load() {
        let p = ins.price
        price = p < 10 ? String(format: "%.4f", p) : p < 1000 ? String(format: "%.2f", p) : String(format: "%.0f", p)
        q2usd = String(format: "%.5f", ins.quoteUSD)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Instrument") {
                    Menu {
                        ForEach(Markets.groups, id: \.self) { g in
                            Section(g) {
                                ForEach(Markets.all.filter { $0.group == g }) { i in
                                    Button(i.id) { sel = i.id }
                                }
                            }
                        }
                    } label: {
                        HStack {
                            Text(ins.id).font(.headline)
                            Spacer()
                            Image(systemName: "chevron.up.chevron.down").foregroundColor(.secondary)
                        }
                    }
                    Text(ins.name).font(.footnote).foregroundColor(.secondary)
                    field("Price (edit to the live price)", $price)
                    field("1 quote unit in USD", $q2usd)
                    Text("Starting prices are rough. Enter the current price and rate for accurate results. Check your broker's contract size.")
                        .font(.caption).foregroundColor(.secondary)
                }
                Section("Profit or loss") {
                    field("Move in \(unit)", $pips)
                    field("Lots", $lots)
                    row("Value of 1 \(unit == "pips" ? "pip" : "point") per lot", money(pipValue))
                    row("Profit or loss", money(profit), big: true)
                    row("Margin needed", money(margin))
                    field("Leverage 1:", $leverage)
                }
                Section("Position size from risk") {
                    field("Account balance ($)", $balance)
                    field("Risk per trade (%)", $riskPct)
                    field("Stop loss in \(unit)", $stop)
                    row("Money at risk", money(riskMoney))
                    row("Lot size", String(format: "%.2f", sizeLots), big: true)
                }
            }
            .navigationTitle("Calculator")
            .onAppear { if price.isEmpty { load() } }
            .onChange(of: sel) { _ in load() }
        }
    }

    private func field(_ title: String, _ text: Binding<String>) -> some View {
        HStack {
            Text(title).font(.subheadline)
            Spacer()
            TextField("0", text: text).keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(maxWidth: 120)
        }
    }
    private func row(_ title: String, _ value: String, big: Bool = false) -> some View {
        HStack {
            Text(title).font(.subheadline)
            Spacer()
            Text(value).font(big ? .title3.bold() : .body).foregroundColor(big ? .green : .primary)
        }
    }
}
