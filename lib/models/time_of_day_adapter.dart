/// TimeOfDay TypeAdapter for Hive
///
/// Serializes TimeOfDay to/from Hive database
library;

import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

/// Adapter for TimeOfDay serialization
class TimeOfDayAdapter extends TypeAdapter<TimeOfDay> {
  @override
  final int typeId = 10; // Unique type ID

  @override
  TimeOfDay read(BinaryReader reader) {
    final hour = reader.readByte();
    final minute = reader.readByte();
    return TimeOfDay(hour: hour, minute: minute);
  }

  @override
  void write(BinaryWriter writer, TimeOfDay obj) {
    writer.writeByte(obj.hour);
    writer.writeByte(obj.minute);
  }
}
