import 'package:ecopatch_app/seed_exchange/models/seed_exchange.dart';
import 'package:ecopatch_app/seed_exchange/models/seed_exchange_options.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _listingJson({
  int id = 1,
  String status = 'available',
  bool isOwner = false,
  bool isRequester = false,
  String? image,
}) =>
    {
      'id': id,
      'title': 'Bibit Mint',
      'item_type': 'seedling',
      'item_type_display': 'Seedling',
      'plant_name': 'Mint',
      'city': 'Depok',
      'transaction_type': 'swap',
      'transaction_type_display': 'Swap',
      'status': status,
      'status_display': 'Available',
      'description': 'Stek sehat siap tanam.',
      'image': image,
      'owner': 'rheina',
      'owner_contact': '08123456789',
      'is_owner': isOwner,
      'is_requester': isRequester,
      'created_at': '2026-11-20T10:15:00Z',
      'updated_at': '2026-11-21T08:00:00Z',
    };

void main() {
  group('SeedExchange.fromJson', () {
    test('membaca seluruh field dari serializer', () {
      final listing = SeedExchange.fromJson(
        _listingJson(image: 'https://example.test/media/seeds/mint.jpg'),
      );

      expect(listing.id, 1);
      expect(listing.title, 'Bibit Mint');
      expect(listing.itemType, 'seedling');
      expect(listing.itemTypeDisplay, 'Seedling');
      expect(listing.plantName, 'Mint');
      expect(listing.city, 'Depok');
      expect(listing.transactionType, 'swap');
      expect(listing.transactionTypeDisplay, 'Swap');
      expect(listing.status, 'available');
      expect(listing.statusDisplay, 'Available');
      expect(listing.description, 'Stek sehat siap tanam.');
      expect(
        listing.image,
        'https://example.test/media/seeds/mint.jpg',
      );
      expect(listing.owner, 'rheina');
      expect(listing.ownerContact, '08123456789');
      expect(listing.isOwner, isFalse);
      expect(listing.isRequester, isFalse);
      expect(listing.createdAt, DateTime.utc(2026, 11, 20, 10, 15));
      expect(listing.updatedAt, DateTime.utc(2026, 11, 21, 8));
    });

    test('is_requester menentukan tombol batal booking', () {
      final requester = SeedExchange.fromJson(
        _listingJson(status: 'requested', isRequester: true),
      );

      expect(requester.isRequester, isTrue);
      expect(requester.canCancelBooking, isTrue);

      final guest = SeedExchange.fromJson(_listingJson(status: 'requested'));

      expect(guest.isRequester, isFalse);
      expect(guest.canCancelBooking, isFalse);
    });

    test('foto kosong dan tanggal rusak tidak membuat parsing gagal', () {
      final json = _listingJson(image: '')
        ..['created_at'] = 'bukan tanggal'
        ..['updated_at'] = null;

      final listing = SeedExchange.fromJson(json);

      expect(listing.image, isNull);
      expect(listing.createdAt, isNull);
      expect(listing.updatedAt, isNull);
    });

    test('id yang hilang atau bertipe lain tidak menjatuhkan parsing', () {
      final missing = SeedExchange.fromJson(_listingJson()..remove('id'));
      final stringId = SeedExchange.fromJson(_listingJson()..['id'] = '7');

      expect(missing.id, 0);
      expect(missing.title, 'Bibit Mint');
      expect(stringId.id, 0);
      expect(stringId.title, 'Bibit Mint');
    });

    test('status menentukan aksi yang tersedia', () {
      final available = SeedExchange.fromJson(_listingJson());
      final ownListing = SeedExchange.fromJson(_listingJson(isOwner: true));
      final requested = SeedExchange.fromJson(
        _listingJson(status: 'requested'),
      );
      final completed = SeedExchange.fromJson(
        _listingJson(status: 'completed'),
      );

      expect(available.canBook, isTrue);
      expect(ownListing.canBook, isFalse);
      expect(requested.isRequested, isTrue);
      expect(requested.canBook, isFalse);
      expect(completed.isCompleted, isTrue);
    });

    test('toJson hanya mengirim field yang bisa diubah', () {
      final listing = SeedExchange.fromJson(_listingJson());

      expect(listing.toJson(), {
        'title': 'Bibit Mint',
        'item_type': 'seedling',
        'plant_name': 'Mint',
        'city': 'Depok',
        'transaction_type': 'swap',
        'description': 'Stek sehat siap tanam.',
      });
    });
  });

  group('SeedExchangePageResult', () {
    test('membaca count, next, dan results', () {
      final page = SeedExchangePageResult.fromJson({
        'count': 3,
        'next': 'https://example.test/api/seeds/?page=2',
        'previous': null,
        'results': [_listingJson(), _listingJson(id: 2)],
      });

      expect(page.count, 3);
      expect(page.hasNext, isTrue);
      expect(page.previous, isNull);
      expect(page.results.map((item) => item.id), [1, 2]);
    });

    test('respons tanpa results dianggap halaman kosong', () {
      final page = SeedExchangePageResult.fromJson(const {});

      expect(page.count, 0);
      expect(page.results, isEmpty);
      expect(page.hasNext, isFalse);
    });
  });

  group('SeedExchangeFilter', () {
    test('filter kosong tidak mengirim query', () {
      expect(const SeedExchangeFilter().toQuery(), isEmpty);
      expect(const SeedExchangeFilter().hasActiveFilters, isFalse);
    });

    test('hanya nilai terisi yang dikirim', () {
      const filter = SeedExchangeFilter(
        itemType: 'seed',
        search: '   ',
        mine: true,
      );

      expect(filter.toQuery(), {'item_type': 'seed', 'mine': 'true'});
      expect(filter.hasActiveFilters, isTrue);
    });

    test('halaman pertama tidak dikirim, halaman berikutnya dikirim', () {
      const filter = SeedExchangeFilter(city: 'Depok');

      expect(filter.toQuery(page: 1), {'city': 'Depok'});
      expect(filter.toQuery(page: 2), {'city': 'Depok', 'page': '2'});
    });

    test('matches menyaring listing lokal untuk tab Booking Saya', () {
      final listing = SeedExchange.fromJson(_listingJson());

      expect(const SeedExchangeFilter().matches(listing), isTrue);
      expect(
        const SeedExchangeFilter(city: 'Bandung').matches(listing),
        isFalse,
      );
      expect(
        const SeedExchangeFilter(itemType: 'seedling').matches(listing),
        isTrue,
      );
      expect(
        const SeedExchangeFilter(status: 'completed').matches(listing),
        isFalse,
      );
      expect(const SeedExchangeFilter(search: 'mint').matches(listing), isTrue);
      expect(
        const SeedExchangeFilter(search: 'rosemary').matches(listing),
        isFalse,
      );
    });
  });

  group('SeedExchangeOptions', () {
    test('label dikenal dan nilai asing dikembalikan apa adanya', () {
      expect(
        SeedExchangeOptions.labelOf(
          SeedExchangeOptions.statuses,
          'requested',
        ),
        'Menunggu konfirmasi',
      );
      expect(
        SeedExchangeOptions.labelOf(SeedExchangeOptions.itemTypes, 'bulb'),
        'bulb',
      );
    });
  });
}
