import 'package:booking/core/config/supabase_config.dart';
import 'package:booking/models/booking_model.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BookingService {
  BookingService._();
  static final BookingService instance = BookingService._();

  SupabaseClient get _client {
    if (!SupabaseConfig.initialized) {
      throw StateError(SupabaseConfig.lastInitError ?? 'Supabase is not initialized.');
    }
    return Supabase.instance.client;
  }

  Future<void> createBooking(BookingModel booking) async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Sign in before confirming a booking.');
    await _client.from('bookings').insert(booking.toDatabase(user.id));
  }

  Future<List<BookingModel>> getMyBookings() async {
    try {
      final user = _client.auth.currentUser;
      debugPrint('[MyBookings] auth.uid()=${user?.id ?? "<null>"}');
      if (user == null) {
        throw StateError('You are not signed in. Please sign in again.');
      }
      final rows = await _client
          .from('bookings')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false);
      debugPrint('[MyBookings] Supabase returned ${rows.length} row(s).');
      if (rows.isNotEmpty) {
        debugPrint('[MyBookings] First row columns: ${rows.first.keys.join(', ')}');
      }
      return rows.asMap().entries.map((entry) {
        try {
          final booking = BookingModel.fromDatabase(entry.value);
          debugPrint(
            '[MyBookings] mapped row ${entry.key}: id=${booking.id}, '
            'title="${booking.movieTitle}", seats=${booking.seats.length}',
          );
          return booking;
        } catch (error, stackTrace) {
          debugPrint('[MyBookings] Row ${entry.key} parse failed: $error');
          debugPrintStack(stackTrace: stackTrace);
          throw FormatException('Booking row ${entry.key} could not be parsed: $error');
        }
      }).toList();
    } catch (error, stackTrace) {
      debugPrint('[MyBookings] Query failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }
}
