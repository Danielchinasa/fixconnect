import 'package:fix_connect_mobile/app/app_config.dart';
import 'package:fix_connect_mobile/app/router/route_names.dart';
import 'package:fix_connect_mobile/core/di/injection_container.dart';
import 'package:fix_connect_mobile/core/utils/assets_helper.dart';
import 'package:fix_connect_mobile/features/bookings/data/models/booking_model.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/pages/booking_detail_page.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/pages/booking_flow_page.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/pages/escrow_payment_page.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/pages/job_completion_page.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/pages/write_review_page.dart';
import 'package:fix_connect_mobile/features/home/data/models/artisan_model.dart';
import 'package:fix_connect_mobile/features/home/presentation/pages/search_results_page.dart';
import 'package:fix_connect_mobile/features/notifications/presentation/pages/notifications_page.dart';
import 'package:fix_connect_mobile/features/support/presentation/pages/help_support_page.dart';
import 'package:fix_connect_mobile/features/support/presentation/pages/terms_privacy_page.dart';
import 'package:fix_connect_mobile/features/home/data/models/service_category_model.dart';
import 'package:fix_connect_mobile/features/home/presentation/pages/all_artisans_page.dart';
import 'package:fix_connect_mobile/features/home/presentation/pages/artisan_profile_page.dart';
import 'package:fix_connect_mobile/features/home/presentation/pages/category_artisans_page.dart';
import 'package:fix_connect_mobile/features/home/presentation/pages/my_artisan_profile_page.dart';
import 'package:fix_connect_mobile/features/home/presentation/pages/home_page.dart';
import 'package:fix_connect_mobile/features/home/presentation/pages/service_detail_page.dart';
import 'package:fix_connect_mobile/features/home/presentation/pages/services_all_page.dart';
import 'package:fix_connect_mobile/features/onboarding/artisan_setup/presentation/pages/artisan_setup_page.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/data/models/otp_args.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/entities/user_entity.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/presentation/blocs/forgot_password_bloc.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/presentation/blocs/login_bloc.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/presentation/blocs/otp_bloc.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/presentation/blocs/reset_password_bloc.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/presentation/blocs/signup_bloc.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/presentation/pages/forgot_password_page.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/presentation/pages/login_page.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/presentation/pages/otp_page.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/presentation/pages/reset_password_page.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/presentation/pages/signup_page.dart';
import 'package:fix_connect_mobile/features/onboarding/carousel/data/carousel_model.dart';
import 'package:fix_connect_mobile/features/onboarding/carousel/presentation/carousel_page.dart';
import 'package:fix_connect_mobile/features/onboarding/splash_gate_page.dart';
import 'package:fix_connect_mobile/features/profile/presentation/pages/artisan_verification_page.dart';
import 'package:fix_connect_mobile/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:fix_connect_mobile/features/profile/presentation/pages/payment_methods_page.dart';
import 'package:fix_connect_mobile/features/profile/presentation/pages/personal_information_page.dart';
import 'package:fix_connect_mobile/features/profile/presentation/pages/saved_addresses_page.dart';
import 'package:fix_connect_mobile/features/profile/presentation/pages/settings_page.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/cubit/booking_cubit.dart';
import 'package:fix_connect_mobile/features/bookings/presentation/cubit/escrow_payment_cubit.dart';
import 'package:fix_connect_mobile/features/profile/presentation/cubit/address_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RouteGenerator {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    // final args = settings.arguments;
    switch (settings.name) {
      case AppRoutes.splash:
        return MaterialPageRoute(builder: (_) => const SplashGatePage());
      case AppRoutes.onboarding:
        return MaterialPageRoute(
          builder: (_) => CarouselPage(
            pages: AppConfig.isArtisan
                ? <CarouselModel>[
                    CarouselModel(
                      image: ImageAssets.carouselSecond(),
                      title: 'Get More Jobs Near You',
                      description:
                          'Receive job requests from customers in your area and grow your business.',
                    ),
                    CarouselModel(
                      image: ImageAssets.carouselFirst(),
                      title: 'Send Your Price & Manage Orders',
                      description:
                          'Review job details, send your quote, and keep track of every booking easily.',
                    ),
                    CarouselModel(
                      image: ImageAssets.carouselThird(),
                      title: 'Get Paid Safely for Every Job',
                      description:
                          'Customer payments are secured before you start and released as soon as the job is done.',
                    ),
                  ]
                : <CarouselModel>[
                    CarouselModel(
                      image: ImageAssets.carouselFirst(),
                      title: 'Find Trusted Workers Near You',
                      description:
                          'Discover verified professionals in your area, reviewed by real customers and ready to help.',
                    ),
                    CarouselModel(
                      image: ImageAssets.carouselSecond(),
                      title: 'Get a Free Quote First',
                      description:
                          'Tell the worker what you need fixed and get a clear price before you pay.',
                    ),
                    CarouselModel(
                      image: ImageAssets.carouselThird(),
                      title: 'Your Money Is Safe Until Done',
                      description:
                          'Your payment is held safely and only released when the work is done to your satisfaction.',
                    ),
                  ],
          ),
        );
      case AppRoutes.login:
        return MaterialPageRoute(
          builder: (_) => BlocProvider(
            create: (_) => sl<LoginBloc>(),
            child: const LoginPage(),
          ),
        );
      case AppRoutes.signup:
        return MaterialPageRoute(
          builder: (_) => BlocProvider(
            create: (_) => sl<SignupBloc>(),
            child: const SignupPage(),
          ),
        );
      case AppRoutes.otp:
        final args = settings.arguments as OtpArgs;
        return MaterialPageRoute(
          builder: (_) => BlocProvider(
            create: (_) => sl<OtpBloc>(),
            child: OtpPage(args: args),
          ),
        );
      case AppRoutes.forgotPassword:
        return MaterialPageRoute(
          builder: (_) => BlocProvider(
            create: (_) => sl<ForgotPasswordBloc>(),
            child: const ForgotPasswordPage(),
          ),
        );
      case AppRoutes.resetPassword:
        final args = settings.arguments as Map<String, String>? ?? const {};
        return MaterialPageRoute(
          builder: (_) => BlocProvider(
            create: (_) => sl<ResetPasswordBloc>(),
            child: ResetPasswordPage(
              email: args['email'] ?? '',
              code: args['code'] ?? '',
            ),
          ),
        );
      case AppRoutes.home:
        final idx = settings.arguments as int?;
        return MaterialPageRoute(
          builder: (_) => HomePage(initialIndex: idx ?? 0),
        );
      case AppRoutes.artisanProfile:
        final artisan = settings.arguments as ArtisanModel;
        return MaterialPageRoute(
          builder: (_) => ArtisanProfilePage(artisan: artisan),
        );
      case AppRoutes.servicesAll:
        return MaterialPageRoute(builder: (_) => const ServicesAllPage());
      case AppRoutes.serviceDetail:
        final service = settings.arguments as ServiceCategoryModel;
        return MaterialPageRoute(
          builder: (_) => ServiceDetailPage(service: service),
        );
      case AppRoutes.settings:
        return MaterialPageRoute(builder: (_) => const SettingsPage());
      case AppRoutes.editProfile:
        return MaterialPageRoute(builder: (_) => const EditProfilePage());
      case AppRoutes.personalInformation:
        return MaterialPageRoute(
          builder: (_) => const PersonalInformationPage(),
        );
      case AppRoutes.paymentMethods:
        return MaterialPageRoute(builder: (_) => const PaymentMethodsPage());
      case AppRoutes.savedAddresses:
        return MaterialPageRoute(builder: (_) => const SavedAddressesPage());
      case AppRoutes.bookingFlow:
        final artisan = settings.arguments as ArtisanModel;
        return MaterialPageRoute(
          builder: (_) => MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => sl<BookingCubit>()),
              BlocProvider(create: (_) => sl<AddressCubit>()..load()),
            ],
            child: BookingFlowPage(artisan: artisan),
          ),
        );
      case AppRoutes.bookingDetail:
        final booking = settings.arguments as BookingModel;
        return MaterialPageRoute(
          builder: (_) => BookingDetailPage(booking: booking),
        );
      case AppRoutes.escrowPayment:
        final booking = settings.arguments as BookingModel;
        return MaterialPageRoute(
          builder: (_) => BlocProvider(
            create: (_) => sl<EscrowPaymentCubit>(),
            child: EscrowPaymentPage(booking: booking),
          ),
        );
      case AppRoutes.jobCompletion:
        final booking = settings.arguments as BookingModel;
        return MaterialPageRoute(
          builder: (_) => JobCompletionPage(booking: booking),
        );
      case AppRoutes.writeReview:
        final booking = settings.arguments as BookingModel;
        return MaterialPageRoute(
          builder: (_) => WriteReviewPage(booking: booking),
        );
      case AppRoutes.notifications:
        return MaterialPageRoute(builder: (_) => const NotificationsPage());
      case AppRoutes.searchResults:
        final query = settings.arguments as String?;
        return MaterialPageRoute(
          builder: (_) => SearchResultsPage(initialQuery: query),
        );
      case AppRoutes.helpSupport:
        return MaterialPageRoute(builder: (_) => const HelpSupportPage());
      case AppRoutes.artisanSetup:
        final user = settings.arguments as UserEntity?;
        return MaterialPageRoute(builder: (_) => ArtisanSetupPage(user: user));
      case AppRoutes.artisanVerification:
        return MaterialPageRoute(
          builder: (_) => const ArtisanVerificationPage(),
        );
      case AppRoutes.artisansAll:
        final artisans = settings.arguments as List<ArtisanModel>;
        return MaterialPageRoute(
          builder: (_) => AllArtisansPage(artisans: artisans),
        );
      case AppRoutes.myArtisanProfile:
        return MaterialPageRoute(builder: (_) => const MyArtisanProfilePage());
      case AppRoutes.categoryArtisans:
        final category = settings.arguments as ServiceCategoryModel;
        return MaterialPageRoute(
          builder: (_) => CategoryArtisansPage(category: category),
        );
      case AppRoutes.termsPrivacy:
        return MaterialPageRoute(builder: (_) => const TermsPrivacyPage());
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(child: Text('No route defined for ${settings.name}')),
          ),
        );
    }
  }
}
