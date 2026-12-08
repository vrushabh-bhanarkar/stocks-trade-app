import 'package:decimal/decimal.dart';

/// Metadata for one of the 10 supported NSE equities.
class StockInfo {
  const StockInfo({
    required this.symbol,
    required this.name,
    required this.sector,
    required this.initialPrice,
    required this.previousClose,
  });

  final String symbol;
  final String name;
  final String sector;
  final Decimal initialPrice;
  final Decimal previousClose;
}

/// Canonical catalog of the 10 stocks used throughout the application.
class StockCatalog {
  StockCatalog._();

  static final List<StockInfo> stocks = <StockInfo>[
    StockInfo(
      symbol: 'RELIANCE',
      name: 'Reliance Industries Ltd.',
      sector: 'Energy',
      initialPrice: Decimal.parse('2945.50'),
      previousClose: Decimal.parse('2918.20'),
    ),
    StockInfo(
      symbol: 'TCS',
      name: 'Tata Consultancy Services',
      sector: 'IT Services',
      initialPrice: Decimal.parse('4128.75'),
      previousClose: Decimal.parse('4152.10'),
    ),
    StockInfo(
      symbol: 'INFY',
      name: 'Infosys Ltd.',
      sector: 'IT Services',
      initialPrice: Decimal.parse('1862.40'),
      previousClose: Decimal.parse('1841.90'),
    ),
    StockInfo(
      symbol: 'HDFCBANK',
      name: 'HDFC Bank Ltd.',
      sector: 'Banking',
      initialPrice: Decimal.parse('1748.20'),
      previousClose: Decimal.parse('1735.00'),
    ),
    StockInfo(
      symbol: 'ICICIBANK',
      name: 'ICICI Bank Ltd.',
      sector: 'Banking',
      initialPrice: Decimal.parse('1312.65'),
      previousClose: Decimal.parse('1324.40'),
    ),
    StockInfo(
      symbol: 'SBIN',
      name: 'State Bank of India',
      sector: 'Banking',
      initialPrice: Decimal.parse('842.30'),
      previousClose: Decimal.parse('831.50'),
    ),
    StockInfo(
      symbol: 'ITC',
      name: 'ITC Ltd.',
      sector: 'FMCG',
      initialPrice: Decimal.parse('478.90'),
      previousClose: Decimal.parse('481.25'),
    ),
    StockInfo(
      symbol: 'LT',
      name: 'Larsen & Toubro Ltd.',
      sector: 'Infrastructure',
      initialPrice: Decimal.parse('3685.15'),
      previousClose: Decimal.parse('3649.80'),
    ),
    StockInfo(
      symbol: 'BHARTIARTL',
      name: 'Bharti Airtel Ltd.',
      sector: 'Telecom',
      initialPrice: Decimal.parse('1624.80'),
      previousClose: Decimal.parse('1608.45'),
    ),
    StockInfo(
      symbol: 'AXISBANK',
      name: 'Axis Bank Ltd.',
      sector: 'Banking',
      initialPrice: Decimal.parse('1168.45'),
      previousClose: Decimal.parse('1179.10'),
    ),
  ];

  static final Map<String, StockInfo> bySymbol = <String, StockInfo>{
    for (final stock in stocks) stock.symbol: stock,
  };

  static final List<String> allSymbols =
      stocks.map((s) => s.symbol).toList(growable: false);

  static StockInfo? find(String symbol) => bySymbol[symbol];

  static bool contains(String symbol) => bySymbol.containsKey(symbol);
}
