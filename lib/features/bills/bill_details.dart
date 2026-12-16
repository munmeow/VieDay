class BillDetails {
  const BillDetails({
    this.endDay, this.installmentCount, this.variableAmount = false,
    this.autoDebit = false, this.method = '', this.note = '',
    this.splitCount = 1, this.offsets = const [7,3,1,0],
    this.hour = 9, this.minute = 0, this.reminderEnabled = true,
  });
  final int? endDay, installmentCount;
  final bool variableAmount, autoDebit, reminderEnabled;
  final String method, note;
  final int splitCount, hour, minute;
  final List<int> offsets;
  void validate(int anchor) {
    if ((endDay != null && endDay! < anchor) ||
        (installmentCount != null && installmentCount! < 1) ||
        splitCount < 1 || hour < 0 || hour > 23 || minute < 0 || minute > 59 ||
        offsets.any((d) => d < 0 || d > 365)) {
      throw ArgumentError('Thông tin kỳ thanh toán hoặc nhắc nhở không hợp lệ.');
    }
  }
}
