import Foundation
import SwiftData

/// Seeds the leaderboard with 200 simulated competitors on first app launch.
/// Idempotent — guarded by UserDefaults flag "leaderboard_seeded".
/// Distribution guarantees entries in every division tier for filter UX:
///   - 67 Rookie  (tradeCount 0–9)
///   - 67 Pro     (tradeCount 10–50)
///   - 66 Expert  (tradeCount 51–120)
/// 200 simulated + 1 real user = 201 total; top 100 by portfolioValue shown in UI.
class LeaderboardSeeder {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    /// Call at app launch from TradeSimApp or LeaderboardView.onAppear. Safe to call repeatedly.
    func seedIfNeeded(guestID: String) {
        guard !UserDefaults.standard.bool(forKey: "leaderboard_seeded") else { return }

        let names = Self.simulatedNames  // 200 unique names

        // Guaranteed-distribution portfolio values:
        // 30% below starting (800–9,999), 50% mid (10K–50K), 20% high (50K–150K)
        var portfolioValues: [Double] = []
        for _ in 0..<60  { portfolioValues.append(Double.random(in: 800...9_999)) }
        for _ in 0..<100 { portfolioValues.append(Double.random(in: 10_000...50_000)) }
        for _ in 0..<40  { portfolioValues.append(Double.random(in: 50_000...150_000)) }
        portfolioValues.shuffle()

        // Guaranteed-distribution trade counts (67 Rookie, 67 Pro, 66 Expert)
        var tradeCounts: [Int] = []
        for _ in 0..<67 { tradeCounts.append(Int.random(in: 0...9)) }
        for _ in 0..<67 { tradeCounts.append(Int.random(in: 10...50)) }
        for _ in 0..<66 { tradeCounts.append(Int.random(in: 51...120)) }
        tradeCounts.shuffle()

        for i in 0..<200 {
            let entry = LeaderboardEntry(
                playerName: names[i],
                portfolioValue: portfolioValues[i],
                tradeCount: tradeCounts[i],
                isRealUser: false
            )
            context.insert(entry)
        }

        // Real user entry — starts at 10,000 coins (starting balance), 0 trades
        let userEntry = LeaderboardEntry(
            playerName: "You",
            portfolioValue: 10_000,
            tradeCount: 0,
            isRealUser: true
        )
        context.insert(userEntry)
        try? context.save()

        UserDefaults.standard.set(true, forKey: "leaderboard_seeded")
    }

    // MARK: - 200 Simulated Player Names

    static let simulatedNames: [String] = [
        "TradingTiger", "CryptoKing", "BullRunner", "GoldSeeker", "MarketWolf",
        "CoinMaster", "ForexFox", "StockSurfer", "BitBaron", "EthereumEagle",
        "SilverSword", "DiamondHands", "MoonRocket", "DayTraderDave", "SwingKing",
        "NightOwlTrader", "BearTamer", "RocketRider", "CryptoPhoenix", "GoldRush99",
        "TechBull", "ValueHunter", "DivYield", "MomentumMax", "ContrarianCarl",
        "QuietMillionaire", "PatientPete", "CompoundKing", "IndexIvan", "ActiveAlex",
        "RiskTakerRay", "SafeBetSam", "HighFreqHank", "LowKeyLeo", "VolatilityVic",
        "TrendFollower", "MeanRevert", "ArbitrageAce", "HedgeFundHero", "RetailRebel",
        "OptionsOliver", "FuturesFrank", "ForexFiona", "CryptoCarla", "GoldGuru",
        "StockStar", "BondBoss", "ETFEllie", "IndexIsabel", "AlphaAdam",
        "BetaBrianna", "GammaGrace", "DeltaDerek", "ThetaTheo", "VegaVince",
        "RhoRachel", "OmegaOmar", "SigmaSophia", "ChiChris", "PsiPaige",
        "NuNate", "MuMia", "LambdaLaura", "KappaKyle", "IotaIris",
        "ZetaZoe", "EpsilonEd", "TauTara", "UpsilonUma", "PhiPhilip",
        "BullishBen", "BearishBob", "NeutralNick", "LongLeah", "ShortSean",
        "MarginMike", "CashCraig", "LeverageLiz", "HedgeHannah", "SpreadSpencer",
        "VolVera", "LiqLiam", "DebtDiana", "EquityEric", "AssetAnna",
        "PortfolioPaul", "AllocationAmy", "RebalanceRob", "DiversifyDee", "ConcentrateConor",
        "MomoMark", "ValueVanessa", "GrowthGreg", "IncomeIan", "BlendBeth",
        "SmallCapStan", "MidCapMegan", "LargeCapLarry", "MicroMolly", "MacroMatt",
        "SectorSally", "FactorFred", "StyleSusan", "TiltingTim", "TacticalTina",
        "PassivePriya", "ActiveArjun", "CoreCelia", "SatelliteSam", "TacticalTad",
        "RiskOnRosa", "RiskOffRex", "DefensiveDan", "AggressiveAva", "ModerateMax",
        "ConservativeCarrie", "SpeculativeStu", "SafetyFirst", "MoonShooter", "EarthBound",
        "CryptoNative", "TradFiTrader", "DeFiDebbie", "NFTNate", "Web3Wanda",
        "BitcoinBeliever", "EthMaximalist", "AltcoinAlan", "StablecoinerSteve", "YieldFarmer",
        "LiquidityLP", "AMMAlex", "StakingSteph", "ValidatorVictor", "NodeNadia",
        "MinerMitch", "WalletWendy", "KeyKen", "SeedSuzie", "LedgerLuke",
        "HardwareHolly", "SoftwareSeth", "ColdCathy", "HotHenry", "CustodialCurt",
        "SelfSovereign", "MultiSigMaria", "ScriptScott", "SmartContractSC", "DAODarla",
        "GovernanceGary", "ProposalPenny", "VoterViola", "DelegatorDon", "StakerStar",
        "YieldYolanda", "APYApril", "TVLTerry", "PoolPeggy", "PairPierre",
        "SlippageSylvia", "ImpermLoss", "FarmingFelicia", "HarvestHector", "CompoundCara",
        "ReinvestRita", "AutoAutomate", "ManualManny", "DollarCostDave", "LumpSumLily",
        "PeriodicPete", "WeeklyWillie", "MonthlyMona", "QuarterlyQuinn", "YearlyYasmin",
        "TaxLossHarvest", "GainGabriel", "LossLeona", "WashSaleWally", "HoldingHazel",
        "TradingTyler", "InvestorIvy", "SpeculatorSpike", "GamblerGabby", "ArbitragerArt",
        "MarketMakerMac", "TakerTrevor", "MakerMeredith", "LimitLorenzo", "MarketMarilyn",
        "StopSteven", "TrailingTracy", "TriggerTrump", "ConditionalCon", "IcebergIce",
        "TwapTasha", "VwapVicky", "AlgoAlgo", "HFTHarold", "LFTLoretta",
        "DayDylan", "SwingSwoozy", "PositionPosie", "ScalpScarlett", "MomentumMoe",
        "ReversalRev", "BreakoutBrady", "PullbackPat", "TrendTrent", "RangeRandy",
        "PatternPam", "SignalSigrid", "IndicatorIndy", "OscillatorOscar", "MomentumMabel"
    ]
}
