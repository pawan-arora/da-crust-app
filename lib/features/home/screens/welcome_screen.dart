import 'package:da_crust_app/core/constants/app_assets.dart';
import 'package:da_crust_app/core/widgets/pill_button.dart';
import 'package:da_crust_app/core/widgets/rounded_network_image.dart';
import 'package:da_crust_app/features/home/screens/about_screen.dart';
import 'package:da_crust_app/features/home/screens/restaurant_closed_screen.dart';
import 'package:da_crust_app/features/home/services/restaurant_service.dart';
import 'package:flutter/material.dart';
import 'package:da_crust_app/features/home/screens/home_screen.dart';
import 'package:google_fonts/google_fonts.dart';

bool hasHomeScreenInitialized = false;

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic>? restaurantData;
  bool isDataLoading = true;
  bool showContent = false;
  bool isRestaurantClosed = false;

  final Color accentGreen = const Color(0xFF10B981);
  //final Color allGold = const Color(0xFFD4A373);
  final Color amberShade = Colors.amber.shade50;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    if (!hasHomeScreenInitialized) {
      _startSequence();
    } else {
      // Already initialized before → skip animation
      restaurantData = RestaurantService.instance.cachedData;
      isDataLoading = false;
      showContent = true;
      isRestaurantClosed = RestaurantService.instance.isRestaurantClosed;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Warm the home screen's header images while the user is still on the
    // welcome screen, so the logo and background are decoded before "Order
    // Now" is tapped (matters most with a cold cache, e.g. incognito).
    precacheImage(const AssetImage(AppAssets.logo), context);
    precacheImage(const AssetImage(AppAssets.pizzaBackground), context);
  }

  Future<void> _startSequence() async {
    // main() has already fetched and cached the restaurant data before
    // runApp, so this resolves straight away on a normal load.
    final data = await RestaurantService.instance.fetchRestaurantData();
    if (!mounted) return;

    setState(() {
      restaurantData = data;
      isDataLoading = false;
      showContent = true;
      isRestaurantClosed = RestaurantService.instance.isRestaurantClosed;
    });

    // Intro: show the photo on its own for a moment, then darken it while
    // the logo, title and buttons fade in together (content opacity is tied
    // to the same controller), ending on the usual overlay strength (0.78).
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    _fadeController.animateTo(
      0.78,
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  String _getFullAddress() {
    final address = restaurantData?['address'] as Map<String, dynamic>?;
    if (address == null) return "";

    final street = address['street'] ?? "";
    final city = address['city'] ?? "";
    final postalCode = address['postalCode'] ?? "";

    return "$street, $city $postalCode".trim();
  }

  @override
  Widget build(BuildContext context) {
    if (hasHomeScreenInitialized) {
      // Re-check on every rebuild rather than trusting the stale
      // `isRestaurantClosed` field above — this flag stays true for the
      // rest of the session once any non-root route has been visited, so
      // without a fresh check here a store that closes mid-session would
      // keep showing HomeScreen to anyone who navigates back to '/'.
      if (RestaurantService.instance.isRestaurantClosed) {
        return RestaurantClosedScreen(
          restaurantData: RestaurantService.instance.cachedData,
          nextOpeningDate: RestaurantService.instance.nextOpeningDate,
        );
      }
      return const HomeScreen();
    }

    if (showContent && isRestaurantClosed) {
      return RestaurantClosedScreen(
        restaurantData: restaurantData,
        nextOpeningDate: RestaurantService.instance.nextOpeningDate,
      );
    }

    _fadeAnimation = Tween<double>(begin: 0.0, end: 0.50).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );

    //final welcomeImage = restaurantData?['welcomeImage'] as String?;
    final logo = restaurantData?['logo'] as String?;
    final name = restaurantData?['name'] ?? "Da Crust";
    final aboutText = restaurantData?['about'] as String? ?? "";
    final fullAddress = _getFullAddress();
    final isMobile = MediaQuery.sizeOf(context).shortestSide < 600;
    //final screenWidth = MediaQuery.of(context).size.width;
    //final buttonWidth = (screenWidth) / 1.5; // Adjusted for better spacing on smaller screens

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background
          Image.asset(
            isMobile
                ? AppAssets.welcomeBackgroundMobile
                : AppAssets.welcomeBackground,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            alignment: Alignment.center,
          ),

          // Dark overlay
          AnimatedBuilder(
            animation: _fadeAnimation,
            builder: (context, child) {
              return Container(
                color: Color.fromRGBO(15, 23, 42, _fadeAnimation.value),
              );
            },
          ),

          FadeTransition(
            // Content goes from invisible to fully visible as the overlay
            // fades in (controller 0 → 0.78).
            opacity: CurvedAnimation(
              parent: _fadeController,
              curve: const Interval(0.0, 0.78),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  const Spacer(
                    flex: 2,
                  ), // pushes content down a bit like the image
                  // ========== LOGO ==========
                  if (showContent && logo != null && logo.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(
                            0xFFF5E6C8,
                          ).withValues(alpha: 0.85),
                          width: 1.5,
                        ),
                      ),
                      child: RoundedNetworkImage(
                        imageUrl: logo,
                        width: 64,
                        height: 64,
                        borderRadius: 50,
                        loaderStrokeWidth: 2,
                        placeholder: Image.asset(
                          AppAssets.logo,
                          fit: BoxFit.cover,
                        ),
                        errorWidget: const Icon(
                          Icons.storefront,
                          size: 28,
                          color: Colors.white54,
                        ),
                      ),
                    ),

                  const SizedBox(height: 18),

                  // ========== TITLE (matches the screenshot font + size) ==========
                  if (showContent)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        // Force the exact two-line look from the image
                        name,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 34, // large like the image
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFFF5E6C8), // creamy gold
                          height: 1.15,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),

                  const SizedBox(height: 10),

                  // ========== ADDRESS ==========
                  if (showContent && fullAddress.isNotEmpty)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.location_on,
                          size: 15,
                          color: const Color(0xFF10B981), // same green
                        ),
                        const SizedBox(width: 4),
                        Text(
                          fullAddress,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: const Color(
                              0xFFF5E6C8,
                            ).withValues(alpha: 0.92),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),

                  const Spacer(
                    flex: 6,
                  ), // big space so buttons sit near the bottom like the image
                  // ========== BUTTONS ==========
                  if (showContent)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 36),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // About Us
                          SizedBox(
                            width: 140,
                            child: PillButton(
                              text: "About Us",
                              isPrimary: false,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => AboutScreen(
                                      aboutText: aboutText,
                                      restaurantName: name,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 14),
                          // ORDER NOW
                          SizedBox(
                            width: 140,
                            child: PillButton(
                              text: "ORDER NOW",
                              isPrimary: true,
                              onTap: () {
                                hasHomeScreenInitialized = true;
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const HomeScreen(),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
