enum ExpenseCategory {
  food('food', 'Food & Dining'),
  groceries('groceries', 'Groceries'),
  transport('transport', 'Transport'),
  shopping('shopping', 'Shopping'),
  entertainment('entertainment', 'Entertainment'),
  bills('bills', 'Bills & Utilities'),
  health('health', 'Health'),
  education('education', 'Education'),
  travel('travel', 'Travel'),
  personalCare('personal_care', 'Personal Care'),
  other('other', 'Other');

  const ExpenseCategory(this.id, this.label);
  final String id;
  final String label;
}

enum PaymentMethod {
  upi('upi', 'UPI'),
  cash('cash', 'Cash'),
  debitCard('debit_card', 'Debit Card'),
  creditCard('credit_card', 'Credit Card'),
  bankTransfer('bank_transfer', 'Bank Transfer'),
  other('other', 'Other');

  const PaymentMethod(this.id, this.label);
  final String id;
  final String label;
}

const maxExpensePaise = 999999999;
const maxNoteLength = 280;

class ExpenseDraft {
  ExpenseDraft({
    required this.amountPaise,
    required this.category,
    required this.paymentMethod,
    required DateTime date,
    String? note,
    this.requestId,
  }) : date = DateTime(
         date.toLocal().year,
         date.toLocal().month,
         date.toLocal().day,
       ),
       note = note == null || note.trim().isEmpty ? null : note.trim() {
    if (amountPaise <= 0 || amountPaise > maxExpensePaise) {
      throw ArgumentError('Amount must be between ₹0.01 and ₹99,99,999.99.');
    }
    if ((this.note?.length ?? 0) > maxNoteLength) {
      throw ArgumentError('Notes must be at most $maxNoteLength characters.');
    }
  }
  final int amountPaise;
  final ExpenseCategory category;
  final PaymentMethod paymentMethod;
  final DateTime date;
  final String? note;
  final String? requestId;
}

class Expense {
  Expense({
    required this.id,
    required this.amountPaise,
    required this.category,
    required this.paymentMethod,
    required DateTime occurredAt,
    this.title,
    String? note,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.userId,
  }) : occurredAt = occurredAt.toLocal(),
       note = note == null || note.trim().isEmpty ? null : note.trim(),
       createdAt = (createdAt ?? occurredAt).toUtc(),
       updatedAt = (updatedAt ?? createdAt ?? occurredAt).toUtc() {
    if (amountPaise <= 0 || amountPaise > maxExpensePaise) {
      throw ArgumentError.value(amountPaise, 'amountPaise');
    }
    if ((this.note?.length ?? 0) > maxNoteLength) {
      throw ArgumentError('Note is too long.');
    }
  }
  final String id;
  final int amountPaise;
  final ExpenseCategory category;
  final PaymentMethod paymentMethod;
  final DateTime occurredAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? note;
  final String? title;
  final String? userId;
}

int compareExpenses(Expense a, Expense b) {
  final byDate = b.occurredAt.compareTo(a.occurredAt);
  if (byDate != 0) return byDate;
  final byCreation = b.createdAt.compareTo(a.createdAt);
  return byCreation != 0 ? byCreation : a.id.compareTo(b.id);
}
