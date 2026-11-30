import 'package:fix_connect_mobile/app/app_config.dart';
import 'package:fix_connect_mobile/app/router/route_names.dart';
import 'package:fix_connect_mobile/app/theme/app_gaps.dart';
import 'package:fix_connect_mobile/app/theme/app_spacing.dart';
import 'package:fix_connect_mobile/core/constants/integer_constants.dart';
import 'package:fix_connect_mobile/core/utils/onboarding_prefs.dart';
import 'package:fix_connect_mobile/core/widgets/button_primary.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/cubit/auth_cubit.dart';
import 'package:fix_connect_mobile/features/onboarding/carousel/data/carousel_model.dart';
import 'package:fix_connect_mobile/features/onboarding/carousel/presentation/carousel_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CarouselPage extends StatefulWidget {
  const CarouselPage({super.key, required this.pages});

  final List<CarouselModel> pages;

  @override
  State<CarouselPage> createState() => _CarouselPageState();
}

class _CarouselPageState extends State<CarouselPage> {
  late PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void onNextPage() {
    final isLastPage = _currentPage == widget.pages.length - 1;
    if (isLastPage) {
      if (AppConfig.isCustomer) {
        context.read<AuthCubit>().continueAsGuest();
      } else {
        OnboardingPrefs.markOnboardingSeen().then((_) {
          if (mounted) {
            Navigator.of(context).pushReplacementNamed(AppRoutes.login);
          }
        });
      }
    } else {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: widget.pages.length,
                onPageChanged: (int page) {
                  setState(() {
                    _currentPage = page;
                  });
                },
                itemBuilder: (BuildContext context, int index) {
                  return CarouselItem(
                    carouselModel: widget.pages[index],
                    color: Theme.of(context).colorScheme.surface,
                  );
                },
              ),
            ),
            // Static bottom section
            AppGaps.h8,
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List<Widget>.generate(
                widget.pages.length,
                (int index) => Container(
                  margin: EdgeInsets.symmetric(horizontal: AppSpacing.custom4),
                  child: AnimatedContainer(
                    duration: const Duration(
                      milliseconds: IntegerConstants.duration300,
                    ),
                    height: AppSpacing.custom8,
                    width: _currentPage == index
                        ? AppSpacing.custom24
                        : AppSpacing.custom8,
                    decoration: BoxDecoration(
                      color: _currentPage == index
                          ? Theme.of(context).primaryColor
                          : Theme.of(context).primaryColor.withOpacity(
                              IntegerConstants.opacity25,
                            ),
                      borderRadius: BorderRadius.circular(AppSpacing.custom4),
                    ),
                  ),
                ),
              ),
            ),
            AppGaps.h24,
            Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.custom16),
              child: ButtonPrimary(
                bgColor: Theme.of(context).primaryColor,
                text: _currentPage == widget.pages.length - 1
                    ? (AppConfig.isCustomer
                        ? 'Browse Services'
                        : 'Get Started')
                    : 'Next',
                onTap: onNextPage,
              ),
            ),
            AppGaps.h16,
          ],
        ),
      ),
    );
  }
}
