// Banking System OOP – Dart console demo

import 'dart:math';

/// ---------- Errors ----------
class BankingException implements Exception {
  final String message;
  BankingException(this.message);
  @override
  String toString() => "BankingException: $message";
}

/// ---------- Interest Interface ----------
abstract class InterestBearing {
  /// monthly interest rate as a decimal (e.g., 0.02 = 2% monthly)
  double get monthlyInterestRate;

  /// compute interest for the current balance (pure function)
  double calculateMonthlyInterest();

  /// apply the calculated interest to balance (state change)
  void applyMonthlyInterest();
}

/// ---------- Transaction Tracking ----------
enum TxType { deposit, withdraw, transferIn, transferOut, fee, interest }

class TransactionRecord {
  final DateTime at;
  final TxType type;
  final double amount; // positive amount recorded
  final String note;

  TransactionRecord(this.type, this.amount, this.note) : at = DateTime.now();

  @override
  String toString() =>
      "[${at.toIso8601String()}] ${type.name.toUpperCase()} \$${amount.toStringAsFixed(2)} — $note";
}

/// ---------- Abstract Base Class ----------
abstract class BankAccount {
  // private fields (library-private in Dart via underscore)
  final String _accountNumber;
  final String _holderName;
  double _balance;

  final List<TransactionRecord> _history = [];

  BankAccount({
    required String accountNumber,
    required String holderName,
    double openingBalance = 0,
  })  : _accountNumber = accountNumber,
        _holderName = holderName,
        _balance = openingBalance {
    if (openingBalance < 0) {
      throw BankingException("Opening balance cannot be negative.");
    }
  }

  // Encapsulation – read-only getters
  String get accountNumber => _accountNumber;
  String get holderName => _holderName;
  double get balance => _balance;

  // Protected-like helpers (still library-private)
  void _credit(double amount, {String note = "credit"}) {
    _balance += amount;
    _history.add(TransactionRecord(TxType.deposit, amount, note));
  }

  void _debit(double amount, {String note = "debit"}) {
    _balance -= amount;
    _history.add(TransactionRecord(TxType.withdraw, amount, note));
  }

  void addHistory(TxType type, double amount, String note) {
    _history.add(TransactionRecord(type, amount, note));
  }

  List<TransactionRecord> get history => List.unmodifiable(_history);

  // Abstract behaviors
  void deposit(double amount);
  void withdraw(double amount);

  // Common utility
  void displayInfo() {
    print("---- Account Info ----");
    print("Type        : ${runtimeType}");
    print("Account No. : $_accountNumber");
    print("Holder Name : $_holderName");
    print("Balance     : \$${_balance.toStringAsFixed(2)}");
  }

  String brief() =>
      "${runtimeType}($_accountNumber) - $_holderName: \$${_balance.toStringAsFixed(2)}";
}

/// ---------- Account Types ----------

class SavingsAccount extends BankAccount implements InterestBearing {
  // Rules:
  // - Min balance: $500
  // - 2% monthly interest
  // - Withdrawal limit: 3 per month
  final double _minBalance = 500;
  int _withdrawalsThisMonth = 0;
  final int _withdrawLimit = 3;

  SavingsAccount({
    required super.accountNumber,
    required super.holderName,
    double openingBalance = 0,
  }) : super(openingBalance: max(openingBalance, 0)) {
    if (openingBalance < _minBalance) {
      // Allow opening but enforce minimum on first withdrawal
      // (or throw here if you want strict opening rule)
    }
  }

  void resetMonthlyCounters() {
    _withdrawalsThisMonth = 0;
  }

  @override
  void deposit(double amount) {
    if (amount <= 0) throw BankingException("Deposit must be positive.");
    _credit(amount, note: "Savings deposit");
  }

  @override
  void withdraw(double amount) {
    if (amount <= 0) throw BankingException("Withdrawal must be positive.");
    if (_withdrawalsThisMonth >= _withdrawLimit) {
      throw BankingException("Savings withdrawal limit (3 per month) reached.");
    }
    if (balance - amount < _minBalance) {
      throw BankingException(
          "Cannot go below minimum balance \$${_minBalance.toStringAsFixed(2)}.");
    }
    _debit(amount, note: "Savings withdrawal");
    _withdrawalsThisMonth++;
  }

  // InterestBearing
  @override
  double get monthlyInterestRate => 0.02;

  @override
  double calculateMonthlyInterest() => balance * monthlyInterestRate;

  @override
  void applyMonthlyInterest() {
    final interest = calculateMonthlyInterest();
    if (interest > 0) {
      _credit(interest, note: "Savings interest");
      addHistory(TxType.interest, interest, "Monthly interest credited");
    }
  }
}

class CheckingAccount extends BankAccount {
  // Rules:
  // - No minimum
  // - $35 overdraft fee if balance goes below 0 after withdrawal
  // - No withdraw limits
  final double _overdraftFee = 35.0;

  CheckingAccount({
    required super.accountNumber,
    required super.holderName,
    double openingBalance = 0,
  }) : super(openingBalance: openingBalance);

  @override
  void deposit(double amount) {
    if (amount <= 0) throw BankingException("Deposit must be positive.");
    _credit(amount, note: "Checking deposit");
  }

  @override
  void withdraw(double amount) {
    if (amount <= 0) throw BankingException("Withdrawal must be positive.");
    final before = balance;
    _debit(amount, note: "Checking withdrawal");
    if (before >= 0 && balance < 0) {
      // Crossed into overdraft -> charge fee
      _debit(_overdraftFee, note: "Overdraft fee");
      addHistory(TxType.fee, _overdraftFee, "Overdraft fee charged");
    }
  }
}

class PremiumAccount extends BankAccount implements InterestBearing {
  // Rules:
  // - Min balance: $10,000
  // - 5% monthly interest
  // - Unlimited free withdrawals (but enforce min balance)
  final double _minBalance = 10000;

  PremiumAccount({
    required super.accountNumber,
    required super.holderName,
    double openingBalance = 0,
  }) : super(openingBalance: openingBalance) {
    if (openingBalance < _minBalance) {
      // Optional: enforce at open-time
      // throw BankingException("Premium requires minimum \$10,000 to open.");
    }
  }

  @override
  void deposit(double amount) {
    if (amount <= 0) throw BankingException("Deposit must be positive.");
    _credit(amount, note: "Premium deposit");
  }

  @override
  void withdraw(double amount) {
    if (amount <= 0) throw BankingException("Withdrawal must be positive.");
    if (balance - amount < _minBalance) {
      throw BankingException(
          "Premium cannot go below \$${_minBalance.toStringAsFixed(2)}.");
    }
    _debit(amount, note: "Premium withdrawal");
  }

  // InterestBearing
  @override
  double get monthlyInterestRate => 0.05;

  @override
  double calculateMonthlyInterest() => balance * monthlyInterestRate;

  @override
  void applyMonthlyInterest() {
    final interest = calculateMonthlyInterest();
    if (interest > 0) {
      _credit(interest, note: "Premium interest");
      addHistory(TxType.interest, interest, "Monthly interest credited");
    }
  }
}

/// ---------- Extension #1: StudentAccount ----------
class StudentAccount extends BankAccount {
  // No fees; maximum balance $5,000 (soft cap on deposits)
  final double _maxBalance = 5000;

  StudentAccount({
    required super.accountNumber,
    required super.holderName,
    double openingBalance = 0,
  }) : super(openingBalance: openingBalance) {
    if (openingBalance > _maxBalance) {
      throw BankingException(
          "Student account max opening balance is \$${_maxBalance.toStringAsFixed(2)}.");
    }
  }

  @override
  void deposit(double amount) {
    if (amount <= 0) throw BankingException("Deposit must be positive.");
    if (balance + amount > _maxBalance) {
      throw BankingException(
          "Deposit rejected: would exceed max \$${_maxBalance.toStringAsFixed(2)}.");
    }
    _credit(amount, note: "Student deposit");
  }

  @override
  void withdraw(double amount) {
    if (amount <= 0) throw BankingException("Withdrawal must be positive.");
    if (amount > balance) {
      throw BankingException("Insufficient funds for student withdrawal.");
    }
    _debit(amount, note: "Student withdrawal");
  }
}

/// ---------- Bank (aggregate / manager) ----------
class Bank {
  final String name;
  final Map<String, BankAccount> _accounts = {};

  Bank(this.name);

  void createAccount(BankAccount account) {
    if (_accounts.containsKey(account.accountNumber)) {
      throw BankingException("Account number already exists.");
    }
    _accounts[account.accountNumber] = account;
  }

  BankAccount? findAccount(String accountNumber) => _accounts[accountNumber];

  void transfer({
    required String fromAcc,
    required String toAcc,
    required double amount,
  }) {
    if (amount <= 0) throw BankingException("Transfer amount must be positive.");
    final from = findAccount(fromAcc);
    final to = findAccount(toAcc);
    if (from == null || to == null) {
      throw BankingException("Invalid account number(s) for transfer.");
    }
    // Perform atomic-like operation (best effort in this simple demo)
    from.withdraw(amount);
    to.deposit(amount);
    from.addHistory(TxType.transferOut, amount, "To ${to.accountNumber}");
    to.addHistory(TxType.transferIn, amount, "From ${from.accountNumber}");
  }

  /// Apply monthly processing:
  /// - Reset counters (e.g., Savings withdrawal count)
  /// - Apply interest to all InterestBearing accounts
  void monthlyProcess() {
  for (final acc in _accounts.values) {
    if (acc is SavingsAccount) {
      acc.resetMonthlyCounters();
    }

    if (acc is InterestBearing) {
      (acc as InterestBearing).applyMonthlyInterest();
    }
  }
}


  void reportAllAccounts() {
    print("====== $name — Accounts Report ======");
    for (final acc in _accounts.values) {
      print(acc.brief());
    }
    print("=====================================");
  }

  void printStatement(String accountNumber) {
    final acc = findAccount(accountNumber);
    if (acc == null) throw BankingException("Account not found.");
    acc.displayInfo();
    print("---- Transactions ----");
    for (final tx in acc.history) {
      print(tx);
    }
    print("----------------------");
  }
}

/// ---------- Demo main ----------
void main() {
  final bank = Bank("Nepal Bank");

  // Create accounts
  final a1 = SavingsAccount(
      accountNumber: "S-1001", holderName: "Aayush", openingBalance: 1200);
  final a2 = CheckingAccount(
      accountNumber: "C-2001", holderName: "Bishal", openingBalance: 300);
  final a3 = PremiumAccount(
      accountNumber: "P-3001", holderName: "Charu", openingBalance: 15000);
  final a4 = StudentAccount(
      accountNumber: "ST-4001", holderName: "Diksha", openingBalance: 200);

  bank.createAccount(a1);
  bank.createAccount(a2);
  bank.createAccount(a3);
  bank.createAccount(a4);

  // Some activity
  a1.deposit(300);
  a1.withdraw(200);
  a1.withdraw(100);
  a1.withdraw(50); // 3rd withdrawal ok
  try {
    a1.withdraw(10); // should fail (limit)
  } catch (e) {
    print(e);
  }

  a2.withdraw(350); // will trigger overdraft fee
  a2.deposit(500);

  a3.withdraw(2000); // stays above 10k minimum
  try {
    a3.withdraw(5000); // would break min 10k
  } catch (e) {
    print(e);
  }

  bank.transfer(fromAcc: "C-2001", toAcc: "S-1001", amount: 100);

  // Student cap test
  try {
    a4.deposit(6000); // exceeds max
  } catch (e) {
    print(e);
  }


}
