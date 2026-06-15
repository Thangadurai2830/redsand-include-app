import 'package:dartz/dartz.dart';
import 'package:flutter_app/core/error/failures.dart';
import 'package:flutter_app/features/seller/data/models/seller_analytics_model.dart';
import 'package:flutter_app/features/seller/data/models/seller_buyer_inquiry_model.dart';
import 'package:flutter_app/features/seller/data/models/seller_lead_model.dart';
import 'package:flutter_app/features/seller/data/models/seller_listing_detail_model.dart';
import 'package:flutter_app/features/seller/data/models/seller_listing_model.dart';
import 'package:flutter_app/features/seller/data/models/seller_profile_model.dart';
import 'package:flutter_app/features/seller/domain/entities/create_listing_params.dart';
import 'package:flutter_app/features/seller/domain/entities/seller_analytics_entity.dart';
import 'package:flutter_app/features/seller/domain/entities/seller_buyer_inquiry_entity.dart';
import 'package:flutter_app/features/seller/domain/entities/seller_lead_entity.dart';
import 'package:flutter_app/features/seller/domain/entities/seller_listing_detail_entity.dart';
import 'package:flutter_app/features/seller/domain/entities/seller_listing_entity.dart';
import 'package:flutter_app/features/seller/domain/entities/seller_listing_status.dart';
import 'package:flutter_app/features/seller/domain/entities/seller_profile_entity.dart';
import 'package:flutter_app/features/seller/domain/repositories/seller_dashboard_repository.dart';
import 'package:flutter_app/features/seller/domain/usecases/create_seller_listing.dart';
import 'package:flutter_app/features/seller/domain/usecases/delete_seller_listing.dart';
import 'package:flutter_app/features/seller/domain/usecases/delete_seller_listing_media.dart';
import 'package:flutter_app/features/seller/domain/usecases/feature_seller_listing.dart';
import 'package:flutter_app/features/seller/domain/usecases/get_seller_analytics.dart';
import 'package:flutter_app/features/seller/domain/usecases/get_seller_inquiries.dart';
import 'package:flutter_app/features/seller/domain/usecases/get_seller_leads.dart';
import 'package:flutter_app/features/seller/domain/usecases/get_seller_listing_detail.dart';
import 'package:flutter_app/features/seller/domain/usecases/get_seller_listings.dart';
import 'package:flutter_app/features/seller/domain/usecases/get_seller_profile.dart';
import 'package:flutter_app/features/seller/domain/usecases/send_counter_offer.dart';
import 'package:flutter_app/features/seller/domain/usecases/update_seller_listing.dart';
import 'package:flutter_app/features/seller/domain/usecases/upload_seller_listing_media.dart';

// ─── Seller Profile Fixtures ──────────────────────────────────────────────────

SellerProfileEntity getSampleSellerProfile() => SellerProfileEntity(
      id: 'seller-1',
      name: 'Priya Sharma',
      email: 'priya@redsand.in',
      phone: '9876543210',
      avatarUrl: 'https://example.com/avatar.jpg',
      bio: 'Experienced real-estate seller in Hyderabad.',
      city: 'Hyderabad',
      totalListings: 10,
      totalSold: 4,
      rating: 4.7,
      isVerified: true,
      memberSince: DateTime(2022, 3, 1),
    );

SellerProfileModel getSampleSellerProfileModel() => SellerProfileModel(
      id: 'seller-1',
      name: 'Priya Sharma',
      email: 'priya@redsand.in',
      phone: '9876543210',
      avatarUrl: 'https://example.com/avatar.jpg',
      bio: 'Experienced real-estate seller in Hyderabad.',
      city: 'Hyderabad',
      totalListings: 10,
      totalSold: 4,
      rating: 4.7,
      isVerified: true,
      memberSince: DateTime(2022, 3, 1),
    );

Map<String, dynamic> getSampleSellerProfileJson() => {
      'data': {
        '_id': 'seller-1',
        'name': 'Priya Sharma',
        'email': 'priya@redsand.in',
        'phone': '9876543210',
        'avatar_url': 'https://example.com/avatar.jpg',
        'bio': 'Experienced real-estate seller in Hyderabad.',
        'city': 'Hyderabad',
        'total_listings': 10,
        'total_sold': 4,
        'rating': 4.7,
        'is_verified': true,
        'member_since': '2022-03-01T00:00:00.000Z',
      }
    };

// ─── Seller Listing Fixtures ──────────────────────────────────────────────────

SellerListingEntity getSampleSellerListing() => const SellerListingEntity(
      id: '1',
      title: 'Modern 3BHK Apartment',
      locality: 'Banjara Hills',
      city: 'Hyderabad',
      imageUrl: 'https://example.com/image.jpg',
      price: 5000000.0,
      bedrooms: 3,
      interestedBuyersCount: 5,
      status: SellerListingStatus.approved,
      isFeatured: true,
    );

SellerListingModel getSampleSellerListingModel() => const SellerListingModel(
      id: '1',
      title: 'Modern 3BHK Apartment',
      locality: 'Banjara Hills',
      city: 'Hyderabad',
      imageUrl: 'https://example.com/image.jpg',
      price: 5000000.0,
      bedrooms: 3,
      interestedBuyersCount: 5,
      status: SellerListingStatus.approved,
      isFeatured: true,
    );

Map<String, dynamic> getSampleSellerListingJson() => {
      'data': [
        {
          '_id': '1',
          'title': 'Modern 3BHK Apartment',
          'locality': 'Banjara Hills',
          'city': 'Hyderabad',
          'image_url': 'https://example.com/image.jpg',
          'price': 5000000.0,
          'bedrooms': 3,
          'interestedBuyersCount': 5,
          'status': 'approved',
          'isFeatured': true,
        }
      ]
    };

// ─── Seller Listing Detail Fixtures ──────────────────────────────────────────

SellerListingDetailEntity getSampleSellerListingDetail() =>
    SellerListingDetailEntity(
      id: '1',
      title: 'Modern 3BHK Apartment',
      description: 'A spacious apartment in Banjara Hills.',
      locality: 'Banjara Hills',
      city: 'Hyderabad',
      state: 'Telangana',
      price: 5000000.0,
      bedrooms: 3,
      bathrooms: 2,
      areaSqFt: 1450.0,
      propertyType: 'Apartment',
      status: SellerListingStatus.approved,
      isFeatured: true,
      media: const [
        SellerListingMediaEntity(
            id: 'm-1', url: 'https://example.com/p1.jpg', type: 'image'),
      ],
      interestedBuyersCount: 5,
      listedAt: DateTime(2024, 1, 10),
      updatedAt: DateTime(2024, 4, 20),
    );

SellerListingDetailModel getSampleSellerListingDetailModel() =>
    SellerListingDetailModel(
      id: '1',
      title: 'Modern 3BHK Apartment',
      description: 'A spacious apartment in Banjara Hills.',
      locality: 'Banjara Hills',
      city: 'Hyderabad',
      state: 'Telangana',
      price: 5000000.0,
      bedrooms: 3,
      bathrooms: 2,
      areaSqFt: 1450.0,
      propertyType: 'Apartment',
      status: SellerListingStatus.approved,
      isFeatured: true,
      media: const [
        SellerListingMediaModel(
            id: 'm-1', url: 'https://example.com/p1.jpg', type: 'image'),
      ],
      interestedBuyersCount: 5,
      listedAt: DateTime(2024, 1, 10),
      updatedAt: DateTime(2024, 4, 20),
    );

Map<String, dynamic> getSampleSellerListingDetailJson() => {
      'data': {
        '_id': '1',
        'title': 'Modern 3BHK Apartment',
        'description': 'A spacious apartment in Banjara Hills.',
        'locality': 'Banjara Hills',
        'city': 'Hyderabad',
        'state': 'Telangana',
        'price': 5000000.0,
        'bedrooms': 3,
        'bathrooms': 2,
        'area_sq_ft': 1450.0,
        'property_type': 'Apartment',
        'status': 'approved',
        'is_featured': true,
        'media': [
          {'_id': 'm-1', 'url': 'https://example.com/p1.jpg', 'type': 'image'}
        ],
        'interested_buyers_count': 5,
        'listed_at': '2024-01-10T00:00:00.000Z',
        'updated_at': '2024-04-20T00:00:00.000Z',
      }
    };

// ─── Seller Lead Fixtures ─────────────────────────────────────────────────────

SellerLeadEntity getSampleSellerLead() => SellerLeadEntity(
      id: 'lead-1',
      buyerName: 'Ravi Kumar',
      buyerEmail: 'ravi@buyer.com',
      buyerPhone: '9988776655',
      listingId: '1',
      listingTitle: 'Modern 3BHK Apartment',
      offerAmount: 4800000.0,
      counterOfferAmount: null,
      status: 'open',
      message: 'I am interested in buying.',
      createdAt: DateTime(2024, 5, 1),
    );

SellerLeadModel getSampleSellerLeadModel() => SellerLeadModel(
      id: 'lead-1',
      buyerName: 'Ravi Kumar',
      buyerEmail: 'ravi@buyer.com',
      buyerPhone: '9988776655',
      listingId: '1',
      listingTitle: 'Modern 3BHK Apartment',
      offerAmount: 4800000.0,
      counterOfferAmount: null,
      status: 'open',
      message: 'I am interested in buying.',
      createdAt: DateTime(2024, 5, 1),
    );

SellerLeadEntity getSampleSellerLeadWithCounter() => SellerLeadEntity(
      id: 'lead-1',
      buyerName: 'Ravi Kumar',
      buyerEmail: 'ravi@buyer.com',
      buyerPhone: '9988776655',
      listingId: '1',
      listingTitle: 'Modern 3BHK Apartment',
      offerAmount: 4800000.0,
      counterOfferAmount: 4900000.0,
      status: 'counter_offered',
      message: 'Counter offer sent.',
      createdAt: DateTime(2024, 5, 1),
    );

Map<String, dynamic> getSampleSellerLeadJson() => {
      'data': {
        '_id': 'lead-1',
        'buyer_name': 'Ravi Kumar',
        'buyer_email': 'ravi@buyer.com',
        'buyer_phone': '9988776655',
        'listing_id': '1',
        'listing_title': 'Modern 3BHK Apartment',
        'offer_amount': 4800000.0,
        'status': 'open',
        'message': 'I am interested in buying.',
        'created_at': '2024-05-01T00:00:00.000Z',
      }
    };

// ─── Seller Inquiry Fixtures ──────────────────────────────────────────────────

SellerBuyerInquiryEntity getSampleSellerInquiry() => SellerBuyerInquiryEntity(
      id: 'inq-1',
      buyerName: 'John Doe',
      listingTitle: 'Modern 3BHK Apartment',
      budget: '50 Lakhs',
      phone: '9876543210',
      email: 'john@example.com',
      note: 'Interested in viewing',
      requestedAt: DateTime(2024, 5, 15),
    );

SellerBuyerInquiryModel getSampleSellerInquiryModel() =>
    SellerBuyerInquiryModel(
      id: 'inq-1',
      buyerName: 'John Doe',
      listingTitle: 'Modern 3BHK Apartment',
      budget: '50 Lakhs',
      phone: '9876543210',
      email: 'john@example.com',
      note: 'Interested in viewing',
      requestedAt: DateTime(2024, 5, 15),
    );

Map<String, dynamic> getSampleSellerInquiryJson() => {
      'data': [
        {
          '_id': 'inq-1',
          'buyer_name': 'John Doe',
          'listing_title': 'Modern 3BHK Apartment',
          'budget': '50 Lakhs',
          'phone': '9876543210',
          'email': 'john@example.com',
          'note': 'Interested in viewing',
          'requestedAt': '2024-05-15T00:00:00.000Z',
        }
      ]
    };

// ─── Seller Analytics Fixtures ────────────────────────────────────────────────

SellerAnalyticsEntity getSampleSellerAnalytics() => const SellerAnalyticsEntity(
      totalListings: 10,
      totalInquiries: 25,
      totalViews: 150,
      totalLeads: 15,
      leadConversionRate: 0.6,
      featuredListings: 3,
      averageResponseMinutes: 45,
      statusBreakdown: {
        SellerListingStatus.approved: 7,
        SellerListingStatus.draft: 2,
        SellerListingStatus.pending: 1,
        SellerListingStatus.flagged: 0,
        SellerListingStatus.sold: 0,
      },
    );

SellerAnalyticsModel getSampleSellerAnalyticsModel() =>
    const SellerAnalyticsModel(
      totalListings: 10,
      totalInquiries: 25,
      totalViews: 150,
      totalLeads: 15,
      leadConversionRate: 0.6,
      featuredListings: 3,
      averageResponseMinutes: 45,
      statusBreakdown: {
        SellerListingStatus.approved: 7,
        SellerListingStatus.draft: 2,
        SellerListingStatus.pending: 1,
        SellerListingStatus.flagged: 0,
        SellerListingStatus.sold: 0,
      },
    );

Map<String, dynamic> getSampleSellerAnalyticsJson() => {
      'data': {
        'total_listings': 10,
        'total_inquiries': 25,
        'total_views': 150,
        'total_leads': 15,
        'lead_conversion_rate': 0.6,
        'featured_listings': 3,
        'average_response_minutes': 45,
        'status_breakdown': {
          'approved': 7,
          'draft': 2,
          'pending': 1,
          'flagged': 0,
          'sold': 0,
        },
      }
    };

// ─── Fake Use Cases ───────────────────────────────────────────────────────────

class FakeGetSellerProfile implements GetSellerProfile {
  final Either<Failure, SellerProfileEntity> result;
  bool called = false;
  FakeGetSellerProfile(this.result);
  @override
  Future<Either<Failure, SellerProfileEntity>> call(params) async {
    called = true;
    return result;
  }

  @override
  SellerDashboardRepository get repository => throw UnimplementedError();
}

class FakeGetSellerListings implements GetSellerListings {
  final Either<Failure, List<SellerListingEntity>> result;
  bool called = false;
  FakeGetSellerListings(this.result);
  @override
  Future<Either<Failure, List<SellerListingEntity>>> call(params) async {
    called = true;
    return result;
  }

  @override
  SellerDashboardRepository get repository => throw UnimplementedError();
}

class FakeCreateSellerListing implements CreateSellerListing {
  final Either<Failure, SellerListingDetailEntity> result;
  bool called = false;
  CreateListingParams? lastParams;
  FakeCreateSellerListing(this.result);
  @override
  Future<Either<Failure, SellerListingDetailEntity>> call(
      CreateListingParams params) async {
    called = true;
    lastParams = params;
    return result;
  }

  @override
  SellerDashboardRepository get repository => throw UnimplementedError();
}

class FakeGetSellerListingDetail implements GetSellerListingDetail {
  final Either<Failure, SellerListingDetailEntity> result;
  bool called = false;
  String? lastId;
  FakeGetSellerListingDetail(this.result);
  @override
  Future<Either<Failure, SellerListingDetailEntity>> call(String id) async {
    called = true;
    lastId = id;
    return result;
  }

  @override
  SellerDashboardRepository get repository => throw UnimplementedError();
}

class FakeUpdateSellerListing implements UpdateSellerListing {
  final Either<Failure, SellerListingDetailEntity> result;
  bool called = false;
  UpdateListingParams? lastParams;
  FakeUpdateSellerListing(this.result);
  @override
  Future<Either<Failure, SellerListingDetailEntity>> call(
      UpdateListingParams params) async {
    called = true;
    lastParams = params;
    return result;
  }

  @override
  SellerDashboardRepository get repository => throw UnimplementedError();
}

class FakeDeleteSellerListing implements DeleteSellerListing {
  final Either<Failure, void> result;
  bool called = false;
  String? lastId;
  FakeDeleteSellerListing(this.result);
  @override
  Future<Either<Failure, void>> call(String id) async {
    called = true;
    lastId = id;
    return result;
  }

  @override
  SellerDashboardRepository get repository => throw UnimplementedError();
}

class FakeUploadSellerListingMedia implements UploadSellerListingMedia {
  final Either<Failure, SellerListingDetailEntity> result;
  bool called = false;
  FakeUploadSellerListingMedia(this.result);
  @override
  Future<Either<Failure, SellerListingDetailEntity>> call(
      UploadListingMediaParams params) async {
    called = true;
    return result;
  }

  @override
  SellerDashboardRepository get repository => throw UnimplementedError();
}

class FakeDeleteSellerListingMedia implements DeleteSellerListingMedia {
  final Either<Failure, void> result;
  bool called = false;
  FakeDeleteSellerListingMedia(this.result);
  @override
  Future<Either<Failure, void>> call(DeleteListingMediaParams params) async {
    called = true;
    return result;
  }

  @override
  SellerDashboardRepository get repository => throw UnimplementedError();
}

class FakeGetSellerLeads implements GetSellerLeads {
  final Either<Failure, List<SellerLeadEntity>> result;
  bool called = false;
  FakeGetSellerLeads(this.result);
  @override
  Future<Either<Failure, List<SellerLeadEntity>>> call(params) async {
    called = true;
    return result;
  }

  @override
  SellerDashboardRepository get repository => throw UnimplementedError();
}

class FakeSendCounterOffer implements SendCounterOffer {
  final Either<Failure, SellerLeadEntity> result;
  bool called = false;
  CounterOfferParams? lastParams;
  FakeSendCounterOffer(this.result);
  @override
  Future<Either<Failure, SellerLeadEntity>> call(
      CounterOfferParams params) async {
    called = true;
    lastParams = params;
    return result;
  }

  @override
  SellerDashboardRepository get repository => throw UnimplementedError();
}

class FakeGetSellerInquiries implements GetSellerInquiries {
  final Either<Failure, List<SellerBuyerInquiryEntity>> result;
  bool called = false;
  FakeGetSellerInquiries(this.result);
  @override
  Future<Either<Failure, List<SellerBuyerInquiryEntity>>> call(params) async {
    called = true;
    return result;
  }

  @override
  SellerDashboardRepository get repository => throw UnimplementedError();
}

class FakeGetSellerAnalytics implements GetSellerAnalytics {
  final Either<Failure, SellerAnalyticsEntity> result;
  bool called = false;
  FakeGetSellerAnalytics(this.result);
  @override
  Future<Either<Failure, SellerAnalyticsEntity>> call(params) async {
    called = true;
    return result;
  }

  @override
  SellerDashboardRepository get repository => throw UnimplementedError();
}

class FakeFeatureSellerListing implements FeatureSellerListing {
  final Either<Failure, void> result;
  bool called = false;
  String? lastListingId;
  FakeFeatureSellerListing(this.result);
  @override
  Future<Either<Failure, void>> call(String listingId) async {
    called = true;
    lastListingId = listingId;
    return result;
  }

  @override
  SellerDashboardRepository get repository => throw UnimplementedError();
}

// ─── Fake Repository (complete — all 13 methods) ─────────────────────────────

class FakeSellerDashboardRepository implements SellerDashboardRepository {
  Failure? failureToThrow;
  SellerProfileEntity? profileToReturn;
  List<SellerListingEntity>? listingsToReturn;
  SellerListingDetailEntity? listingDetailToReturn;
  List<SellerLeadEntity>? leadsToReturn;
  List<SellerBuyerInquiryEntity>? inquiriesToReturn;
  SellerAnalyticsEntity? analyticsToReturn;

  @override
  Future<Either<Failure, SellerProfileEntity>> getSellerProfile() async {
    if (failureToThrow != null) return Left(failureToThrow!);
    return Right(profileToReturn ?? getSampleSellerProfile());
  }

  @override
  Future<Either<Failure, List<SellerListingEntity>>> getListings() async {
    if (failureToThrow != null) return Left(failureToThrow!);
    return Right(listingsToReturn ?? [getSampleSellerListing()]);
  }

  @override
  Future<Either<Failure, SellerListingDetailEntity>> createListing(
      CreateListingParams params) async {
    if (failureToThrow != null) return Left(failureToThrow!);
    return Right(listingDetailToReturn ?? getSampleSellerListingDetail());
  }

  @override
  Future<Either<Failure, SellerListingDetailEntity>> getListingDetail(
      String listingId) async {
    if (failureToThrow != null) return Left(failureToThrow!);
    return Right(listingDetailToReturn ?? getSampleSellerListingDetail());
  }

  @override
  Future<Either<Failure, SellerListingDetailEntity>> updateListing(
      UpdateListingParams params) async {
    if (failureToThrow != null) return Left(failureToThrow!);
    return Right(listingDetailToReturn ?? getSampleSellerListingDetail());
  }

  @override
  Future<Either<Failure, void>> deleteListing(String listingId) async {
    if (failureToThrow != null) return Left(failureToThrow!);
    return const Right(null);
  }

  @override
  Future<Either<Failure, SellerListingDetailEntity>> uploadListingMedia(
      UploadListingMediaParams params) async {
    if (failureToThrow != null) return Left(failureToThrow!);
    return Right(listingDetailToReturn ?? getSampleSellerListingDetail());
  }

  @override
  Future<Either<Failure, void>> deleteListingMedia(
      DeleteListingMediaParams params) async {
    if (failureToThrow != null) return Left(failureToThrow!);
    return const Right(null);
  }

  @override
  Future<Either<Failure, List<SellerLeadEntity>>> getLeads() async {
    if (failureToThrow != null) return Left(failureToThrow!);
    return Right(leadsToReturn ?? [getSampleSellerLead()]);
  }

  @override
  Future<Either<Failure, SellerLeadEntity>> sendCounterOffer(
      CounterOfferParams params) async {
    if (failureToThrow != null) return Left(failureToThrow!);
    return Right(getSampleSellerLeadWithCounter());
  }

  @override
  Future<Either<Failure, SellerAnalyticsEntity>> getAnalytics() async {
    if (failureToThrow != null) return Left(failureToThrow!);
    return Right(analyticsToReturn ?? getSampleSellerAnalytics());
  }

  @override
  Future<Either<Failure, List<SellerBuyerInquiryEntity>>> getInquiries() async {
    if (failureToThrow != null) return Left(failureToThrow!);
    return Right(inquiriesToReturn ?? [getSampleSellerInquiry()]);
  }

  @override
  Future<Either<Failure, void>> featureListing(String listingId) async {
    if (failureToThrow != null) return Left(failureToThrow!);
    return const Right(null);
  }
}
