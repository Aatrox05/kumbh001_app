import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_bn.dart';
import 'app_localizations_en.dart';
import 'app_localizations_gu.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_kn.dart';
import 'app_localizations_ml.dart';
import 'app_localizations_mr.dart';
import 'app_localizations_te.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('bn'),
    Locale('en'),
    Locale('gu'),
    Locale('hi'),
    Locale('kn'),
    Locale('ml'),
    Locale('mr'),
    Locale('te')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Kumbh Mela'**
  String get appTitle;

  /// No description provided for @chooseYourLanguage.
  ///
  /// In en, this message translates to:
  /// **'Choose your Language'**
  String get chooseYourLanguage;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @explore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get explore;

  /// No description provided for @map.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get map;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @sos.
  ///
  /// In en, this message translates to:
  /// **'SOS'**
  String get sos;

  /// No description provided for @planMyVisit.
  ///
  /// In en, this message translates to:
  /// **'Plan My Visit'**
  String get planMyVisit;

  /// No description provided for @emergencyHelpNeeded.
  ///
  /// In en, this message translates to:
  /// **'Emergency help needed?'**
  String get emergencyHelpNeeded;

  /// No description provided for @holdToCall.
  ///
  /// In en, this message translates to:
  /// **'Just hold the button to call'**
  String get holdToCall;

  /// No description provided for @whatsYourEmergency.
  ///
  /// In en, this message translates to:
  /// **'What\'s your emergency?'**
  String get whatsYourEmergency;

  /// No description provided for @policeHelpline.
  ///
  /// In en, this message translates to:
  /// **'Police Helpline'**
  String get policeHelpline;

  /// No description provided for @ambulanceService.
  ///
  /// In en, this message translates to:
  /// **'Ambulance Service'**
  String get ambulanceService;

  /// No description provided for @lostAndFound.
  ///
  /// In en, this message translates to:
  /// **'Lost & Found'**
  String get lostAndFound;

  /// No description provided for @familySafety.
  ///
  /// In en, this message translates to:
  /// **'Family Safety'**
  String get familySafety;

  /// No description provided for @aiAssistant.
  ///
  /// In en, this message translates to:
  /// **'AI Assistant'**
  String get aiAssistant;

  /// No description provided for @reportLost.
  ///
  /// In en, this message translates to:
  /// **'Report Lost'**
  String get reportLost;

  /// No description provided for @reportFound.
  ///
  /// In en, this message translates to:
  /// **'Report Found'**
  String get reportFound;

  /// No description provided for @helpAndSafety.
  ///
  /// In en, this message translates to:
  /// **'Help & Safety'**
  String get helpAndSafety;

  /// No description provided for @discover.
  ///
  /// In en, this message translates to:
  /// **'Discover'**
  String get discover;

  /// No description provided for @interestingPlaces.
  ///
  /// In en, this message translates to:
  /// **'interesting places'**
  String get interestingPlaces;

  /// No description provided for @popularLocations.
  ///
  /// In en, this message translates to:
  /// **'Popular locations'**
  String get popularLocations;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAll;

  /// No description provided for @searchLocation.
  ///
  /// In en, this message translates to:
  /// **'Search for a location'**
  String get searchLocation;

  /// No description provided for @bestDelicacies.
  ///
  /// In en, this message translates to:
  /// **'Best delicacies'**
  String get bestDelicacies;

  /// No description provided for @events.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get events;

  /// No description provided for @doSAndDonTs.
  ///
  /// In en, this message translates to:
  /// **'Do’s & Don’ts'**
  String get doSAndDonTs;

  /// No description provided for @keyAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Key Announcement'**
  String get keyAnnouncement;

  /// No description provided for @faqs.
  ///
  /// In en, this message translates to:
  /// **'FAQs'**
  String get faqs;

  /// No description provided for @studyOnKumbh.
  ///
  /// In en, this message translates to:
  /// **'Study on Kumbh'**
  String get studyOnKumbh;

  /// No description provided for @placeToExplore.
  ///
  /// In en, this message translates to:
  /// **'Place to Explore'**
  String get placeToExplore;

  /// No description provided for @spiritualPath.
  ///
  /// In en, this message translates to:
  /// **'Spiritual Path'**
  String get spiritualPath;

  /// No description provided for @todaysEvent.
  ///
  /// In en, this message translates to:
  /// **'Today’s Event'**
  String get todaysEvent;

  /// No description provided for @explorePlacesTitle.
  ///
  /// In en, this message translates to:
  /// **'Explore places'**
  String get explorePlacesTitle;

  /// No description provided for @explorePlacesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find temples, ghats, food and services.'**
  String get explorePlacesSubtitle;

  /// No description provided for @searchPlacesOrServices.
  ///
  /// In en, this message translates to:
  /// **'Search places or services'**
  String get searchPlacesOrServices;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// No description provided for @noPlacesMatch.
  ///
  /// In en, this message translates to:
  /// **'No places match your filters.'**
  String get noPlacesMatch;

  /// No description provided for @tryAdjustingFilters.
  ///
  /// In en, this message translates to:
  /// **'Try adjusting or clearing the filters.'**
  String get tryAdjustingFilters;

  /// No description provided for @foodDataSyncing.
  ///
  /// In en, this message translates to:
  /// **'Nashik food data is being synced. Pull to refresh.'**
  String get foodDataSyncing;

  /// No description provided for @categoryAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get categoryAll;

  /// No description provided for @categoryGhats.
  ///
  /// In en, this message translates to:
  /// **'Ghats'**
  String get categoryGhats;

  /// No description provided for @categoryTemples.
  ///
  /// In en, this message translates to:
  /// **'Temples'**
  String get categoryTemples;

  /// No description provided for @categoryParking.
  ///
  /// In en, this message translates to:
  /// **'Parking'**
  String get categoryParking;

  /// No description provided for @categoryHotels.
  ///
  /// In en, this message translates to:
  /// **'Hotels'**
  String get categoryHotels;

  /// No description provided for @categoryRestaurants.
  ///
  /// In en, this message translates to:
  /// **'Restaurants'**
  String get categoryRestaurants;

  /// No description provided for @categoryHelpCenters.
  ///
  /// In en, this message translates to:
  /// **'Help Centers'**
  String get categoryHelpCenters;

  /// No description provided for @categoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get categoryLabel;

  /// No description provided for @crowdLevelLabel.
  ///
  /// In en, this message translates to:
  /// **'Crowd Level'**
  String get crowdLevelLabel;

  /// No description provided for @crowdLabel.
  ///
  /// In en, this message translates to:
  /// **'Crowd'**
  String get crowdLabel;

  /// No description provided for @crowdLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get crowdLow;

  /// No description provided for @crowdMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get crowdMedium;

  /// No description provided for @crowdHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get crowdHigh;

  /// No description provided for @showVerifiedOnly.
  ///
  /// In en, this message translates to:
  /// **'Show verified places only'**
  String get showVerifiedOnly;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear Filters'**
  String get clearFilters;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @verified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get verified;

  /// No description provided for @kmAway.
  ///
  /// In en, this message translates to:
  /// **'km away'**
  String get kmAway;

  /// No description provided for @aboutThisPlace.
  ///
  /// In en, this message translates to:
  /// **'About this place'**
  String get aboutThisPlace;

  /// No description provided for @noDescriptionAvailable.
  ///
  /// In en, this message translates to:
  /// **'No description available for this place.'**
  String get noDescriptionAvailable;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @tapToOpenMaps.
  ///
  /// In en, this message translates to:
  /// **'Tap to open in Maps'**
  String get tapToOpenMaps;

  /// No description provided for @getDirections.
  ///
  /// In en, this message translates to:
  /// **'Get Directions'**
  String get getDirections;

  /// No description provided for @couldNotOpenMaps.
  ///
  /// In en, this message translates to:
  /// **'Could not open maps'**
  String get couldNotOpenMaps;

  /// No description provided for @firefighters.
  ///
  /// In en, this message translates to:
  /// **'Firefighters'**
  String get firefighters;

  /// No description provided for @womenHelpline.
  ///
  /// In en, this message translates to:
  /// **'Women Helpline'**
  String get womenHelpline;

  /// No description provided for @nationalEmergency.
  ///
  /// In en, this message translates to:
  /// **'National Emergency'**
  String get nationalEmergency;

  /// No description provided for @pressAndHold.
  ///
  /// In en, this message translates to:
  /// **'Press and hold for 5 seconds'**
  String get pressAndHold;

  /// No description provided for @holdSeconds.
  ///
  /// In en, this message translates to:
  /// **'Hold: {seconds}s...'**
  String holdSeconds(int seconds);

  /// No description provided for @callOption.
  ///
  /// In en, this message translates to:
  /// **'Call {name}?'**
  String callOption(String name);

  /// No description provided for @openDialer.
  ///
  /// In en, this message translates to:
  /// **'This will open your phone dialer.'**
  String get openDialer;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @call.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get call;

  /// No description provided for @contactUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Contact Unavailable'**
  String get contactUnavailable;

  /// No description provided for @contactUnavailableMsg.
  ///
  /// In en, this message translates to:
  /// **'Verified emergency contact is currently unavailable.\nPlease use your device\'s emergency calling options.'**
  String get contactUnavailableMsg;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @sosAlreadySubmitted.
  ///
  /// In en, this message translates to:
  /// **'SOS already submitted recently. Please wait for authorities to respond.'**
  String get sosAlreadySubmitted;

  /// No description provided for @sosTransmitted.
  ///
  /// In en, this message translates to:
  /// **'SOS Request Transmitted'**
  String get sosTransmitted;

  /// No description provided for @sosNetworkOffline.
  ///
  /// In en, this message translates to:
  /// **'Network Offline — SMS Fallback'**
  String get sosNetworkOffline;

  /// No description provided for @sosTransmittedMsg.
  ///
  /// In en, this message translates to:
  /// **'SOS distress signal transmitted to server. Awaiting authority acknowledgment.'**
  String get sosTransmittedMsg;

  /// No description provided for @sosOfflineMsg.
  ///
  /// In en, this message translates to:
  /// **'Network unavailable. Attempting to open SMS with your emergency contacts.'**
  String get sosOfflineMsg;

  /// No description provided for @couldNotOpenSms.
  ///
  /// In en, this message translates to:
  /// **'Could not open SMS app. Please contact authorities directly.'**
  String get couldNotOpenSms;

  /// No description provided for @couldNotOpenDialer.
  ///
  /// In en, this message translates to:
  /// **'Could not open phone dialer. Please dial manually.'**
  String get couldNotOpenDialer;

  /// No description provided for @iAmLost.
  ///
  /// In en, this message translates to:
  /// **'I am lost'**
  String get iAmLost;

  /// No description provided for @iAmLostHelp.
  ///
  /// In en, this message translates to:
  /// **'Get help finding the nearest police booth.'**
  String get iAmLostHelp;

  /// No description provided for @iNeedDoctor.
  ///
  /// In en, this message translates to:
  /// **'I need a doctor'**
  String get iNeedDoctor;

  /// No description provided for @iNeedDoctorHelp.
  ///
  /// In en, this message translates to:
  /// **'Find nearest medical camps & hospitals.'**
  String get iNeedDoctorHelp;

  /// No description provided for @kumbhEvents.
  ///
  /// In en, this message translates to:
  /// **'Kumbh Events'**
  String get kumbhEvents;

  /// No description provided for @couldNotLoadEvents.
  ///
  /// In en, this message translates to:
  /// **'Could not load events.'**
  String get couldNotLoadEvents;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @noEventsAvailable.
  ///
  /// In en, this message translates to:
  /// **'No events available.\nCheck back soon!'**
  String get noEventsAvailable;

  /// No description provided for @aboutThisEvent.
  ///
  /// In en, this message translates to:
  /// **'About this Event'**
  String get aboutThisEvent;

  /// No description provided for @noEventDetails.
  ///
  /// In en, this message translates to:
  /// **'No additional details available for this event.'**
  String get noEventDetails;

  /// No description provided for @starts.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get starts;

  /// No description provided for @ends.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get ends;

  /// No description provided for @kumbhUpdatesNotices.
  ///
  /// In en, this message translates to:
  /// **'Kumbh Updates & Notices'**
  String get kumbhUpdatesNotices;

  /// No description provided for @triggerSync.
  ///
  /// In en, this message translates to:
  /// **'Trigger Sync'**
  String get triggerSync;

  /// No description provided for @enableNotifications.
  ///
  /// In en, this message translates to:
  /// **'Enable notifications to receive critical crowd safety alerts.'**
  String get enableNotifications;

  /// No description provided for @enable.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get enable;

  /// No description provided for @searchNotices.
  ///
  /// In en, this message translates to:
  /// **'Search notices, traffic, events...'**
  String get searchNotices;

  /// No description provided for @noNoticesMatching.
  ///
  /// In en, this message translates to:
  /// **'No notices matching'**
  String get noNoticesMatching;

  /// No description provided for @infoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Verified information is currently unavailable.\nPlease pull down to refresh.'**
  String get infoUnavailable;

  /// No description provided for @categoryOfficial.
  ///
  /// In en, this message translates to:
  /// **'Official'**
  String get categoryOfficial;

  /// No description provided for @categoryNews.
  ///
  /// In en, this message translates to:
  /// **'News'**
  String get categoryNews;

  /// No description provided for @categorySafety.
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get categorySafety;

  /// No description provided for @categoryTraffic.
  ///
  /// In en, this message translates to:
  /// **'Traffic'**
  String get categoryTraffic;

  /// No description provided for @categoryEvents.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get categoryEvents;

  /// No description provided for @categoryEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get categoryEmergency;

  /// No description provided for @updatedJustNow.
  ///
  /// In en, this message translates to:
  /// **'Updated just now'**
  String get updatedJustNow;

  /// No description provided for @syncingLatest.
  ///
  /// In en, this message translates to:
  /// **'Synchronizing latest changes...'**
  String get syncingLatest;

  /// No description provided for @offlineCached.
  ///
  /// In en, this message translates to:
  /// **'Offline · Showing cached information'**
  String get offlineCached;

  /// No description provided for @syncFailedRetrying.
  ///
  /// In en, this message translates to:
  /// **'Sync failed · Retrying automatically'**
  String get syncFailedRetrying;

  /// No description provided for @officialNotice.
  ///
  /// In en, this message translates to:
  /// **'OFFICIAL NOTICE'**
  String get officialNotice;

  /// No description provided for @newsAndUpdates.
  ///
  /// In en, this message translates to:
  /// **'NEWS & UPDATES'**
  String get newsAndUpdates;

  /// No description provided for @detailsLabel.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get detailsLabel;

  /// No description provided for @sourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get sourceLabel;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @uploadPhoto.
  ///
  /// In en, this message translates to:
  /// **'Upload Photo'**
  String get uploadPhoto;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take Photo'**
  String get takePhoto;

  /// No description provided for @openCamera.
  ///
  /// In en, this message translates to:
  /// **'Open camera to capture a new photo'**
  String get openCamera;

  /// No description provided for @chooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from Gallery'**
  String get chooseFromGallery;

  /// No description provided for @selectFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Select an existing photo from gallery'**
  String get selectFromGallery;

  /// No description provided for @imageTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Image file is too large. Max 10MB.'**
  String get imageTooLarge;

  /// No description provided for @permissionRequired.
  ///
  /// In en, this message translates to:
  /// **'Permission required to access photos. Please enable in your device settings.'**
  String get permissionRequired;

  /// No description provided for @reportLostPerson.
  ///
  /// In en, this message translates to:
  /// **'Report Lost Person'**
  String get reportLostPerson;

  /// No description provided for @reportFoundPerson.
  ///
  /// In en, this message translates to:
  /// **'Report Found/Safe Person'**
  String get reportFoundPerson;

  /// No description provided for @fullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullName;

  /// No description provided for @enterFullName.
  ///
  /// In en, this message translates to:
  /// **'Enter full name'**
  String get enterFullName;

  /// No description provided for @age.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get age;

  /// No description provided for @gender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get gender;

  /// No description provided for @genderSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get genderSelect;

  /// No description provided for @genderMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get genderMale;

  /// No description provided for @genderFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get genderFemale;

  /// No description provided for @genderOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get genderOther;

  /// No description provided for @lastSeenLocation.
  ///
  /// In en, this message translates to:
  /// **'Last Seen Location'**
  String get lastSeenLocation;

  /// No description provided for @contactNumber.
  ///
  /// In en, this message translates to:
  /// **'Contact Number'**
  String get contactNumber;

  /// No description provided for @enterContact.
  ///
  /// In en, this message translates to:
  /// **'Enter contact'**
  String get enterContact;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @enterPersonDetails.
  ///
  /// In en, this message translates to:
  /// **'Enter any information related to this person...'**
  String get enterPersonDetails;

  /// No description provided for @fillRequiredFields.
  ///
  /// In en, this message translates to:
  /// **'Please fill all required fields'**
  String get fillRequiredFields;

  /// No description provided for @failedToProcessImage.
  ///
  /// In en, this message translates to:
  /// **'Failed to process image'**
  String get failedToProcessImage;

  /// No description provided for @reportSubmittedCloud.
  ///
  /// In en, this message translates to:
  /// **'Report submitted to cloud! Awaiting authorized verification.'**
  String get reportSubmittedCloud;

  /// No description provided for @reportSavedDevice.
  ///
  /// In en, this message translates to:
  /// **'Report saved on this device — waiting to upload when online.'**
  String get reportSavedDevice;

  /// No description provided for @processing.
  ///
  /// In en, this message translates to:
  /// **'Processing...'**
  String get processing;

  /// No description provided for @submitReport.
  ///
  /// In en, this message translates to:
  /// **'Submit Report'**
  String get submitReport;

  /// No description provided for @mySubmissions.
  ///
  /// In en, this message translates to:
  /// **'My Submissions'**
  String get mySubmissions;

  /// No description provided for @photoSelected.
  ///
  /// In en, this message translates to:
  /// **'Photo selected'**
  String get photoSelected;

  /// No description provided for @replace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replace;

  /// No description provided for @deleteLabel.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteLabel;

  /// No description provided for @processingImage.
  ///
  /// In en, this message translates to:
  /// **'Processing image...'**
  String get processingImage;

  /// No description provided for @reportLostTab.
  ///
  /// In en, this message translates to:
  /// **'Report lost'**
  String get reportLostTab;

  /// No description provided for @safeFoundTab.
  ///
  /// In en, this message translates to:
  /// **'Safe/Found'**
  String get safeFoundTab;

  /// No description provided for @statusApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved & Published'**
  String get statusApproved;

  /// No description provided for @statusPendingReview.
  ///
  /// In en, this message translates to:
  /// **'Awaiting Verification'**
  String get statusPendingReview;

  /// No description provided for @statusResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get statusResolved;

  /// No description provided for @statusWaitingUpload.
  ///
  /// In en, this message translates to:
  /// **'Waiting to Upload'**
  String get statusWaitingUpload;

  /// No description provided for @stayConnectedSafe.
  ///
  /// In en, this message translates to:
  /// **'Stay connected and safe'**
  String get stayConnectedSafe;

  /// No description provided for @lostFoundSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Lost/Found something? Find it here.'**
  String get lostFoundSubtitle;

  /// No description provided for @authoritySosDesk.
  ///
  /// In en, this message translates to:
  /// **'Authority SOS Command Desk'**
  String get authoritySosDesk;

  /// No description provided for @policeDispatch.
  ///
  /// In en, this message translates to:
  /// **'Police & Medical Incident Dispatch'**
  String get policeDispatch;

  /// No description provided for @quickLinks.
  ///
  /// In en, this message translates to:
  /// **'Quick Links'**
  String get quickLinks;

  /// No description provided for @weAreHereToHelp.
  ///
  /// In en, this message translates to:
  /// **'We are here to help you,\nwhat help you need?'**
  String get weAreHereToHelp;

  /// No description provided for @planMyVisitTitle.
  ///
  /// In en, this message translates to:
  /// **'Plan My Visit'**
  String get planMyVisitTitle;

  /// No description provided for @tellUsBasics.
  ///
  /// In en, this message translates to:
  /// **'Tell us the basics. Adjust details later.'**
  String get tellUsBasics;

  /// No description provided for @stepOneOfTwo.
  ///
  /// In en, this message translates to:
  /// **'STEP 1 OF 2'**
  String get stepOneOfTwo;

  /// No description provided for @whereAreYouFrom.
  ///
  /// In en, this message translates to:
  /// **'Where are you travelling from?'**
  String get whereAreYouFrom;

  /// No description provided for @enterCity.
  ///
  /// In en, this message translates to:
  /// **'Enter your city or hometown'**
  String get enterCity;

  /// No description provided for @howLongStay.
  ///
  /// In en, this message translates to:
  /// **'How long will you stay?'**
  String get howLongStay;

  /// No description provided for @day.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get day;

  /// No description provided for @days.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get days;

  /// No description provided for @minOneDay.
  ///
  /// In en, this message translates to:
  /// **'Min: 1 Day'**
  String get minOneDay;

  /// No description provided for @maxThirtyDays.
  ///
  /// In en, this message translates to:
  /// **'Max: 30 Days'**
  String get maxThirtyDays;

  /// No description provided for @customDays.
  ///
  /// In en, this message translates to:
  /// **'Custom days (1-30):'**
  String get customDays;

  /// No description provided for @enterOrigin.
  ///
  /// In en, this message translates to:
  /// **'Please enter where you are travelling from'**
  String get enterOrigin;

  /// No description provided for @whoIsTravelling.
  ///
  /// In en, this message translates to:
  /// **'Who is travelling?'**
  String get whoIsTravelling;

  /// No description provided for @solo.
  ///
  /// In en, this message translates to:
  /// **'Solo'**
  String get solo;

  /// No description provided for @family.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get family;

  /// No description provided for @group.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get group;

  /// No description provided for @preferredTransport.
  ///
  /// In en, this message translates to:
  /// **'Preferred transport (optional)'**
  String get preferredTransport;

  /// No description provided for @train.
  ///
  /// In en, this message translates to:
  /// **'Train'**
  String get train;

  /// No description provided for @bus.
  ///
  /// In en, this message translates to:
  /// **'Bus'**
  String get bus;

  /// No description provided for @car.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get car;

  /// No description provided for @flight.
  ///
  /// In en, this message translates to:
  /// **'Flight'**
  String get flight;

  /// No description provided for @budgetLabel.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get budgetLabel;

  /// No description provided for @estimatedBudget.
  ///
  /// In en, this message translates to:
  /// **'What\'s your estimated budget?'**
  String get estimatedBudget;

  /// No description provided for @minBudget.
  ///
  /// In en, this message translates to:
  /// **'Min: ₹1,000'**
  String get minBudget;

  /// No description provided for @maxBudget.
  ///
  /// In en, this message translates to:
  /// **'Max: ₹1,00,000'**
  String get maxBudget;

  /// No description provided for @enterCustomAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter custom amount:'**
  String get enterCustomAmount;

  /// No description provided for @budgetLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get budgetLow;

  /// No description provided for @budgetMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get budgetMedium;

  /// No description provided for @budgetFlexible.
  ///
  /// In en, this message translates to:
  /// **'Flexible'**
  String get budgetFlexible;

  /// No description provided for @personalizeNote.
  ///
  /// In en, this message translates to:
  /// **'Your details personalize a suggested itinerary.'**
  String get personalizeNote;

  /// No description provided for @createMyPlan.
  ///
  /// In en, this message translates to:
  /// **'Create my plan  →'**
  String get createMyPlan;

  /// No description provided for @suggestedNotBookings.
  ///
  /// In en, this message translates to:
  /// **'Suggested plans are not bookings.'**
  String get suggestedNotBookings;

  /// No description provided for @welcomeToNashik.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Nashik'**
  String get welcomeToNashik;

  /// No description provided for @simhasthaGuide.
  ///
  /// In en, this message translates to:
  /// **'Simhastha Nashik Guide'**
  String get simhasthaGuide;

  /// No description provided for @planSimplyTravelSafely.
  ///
  /// In en, this message translates to:
  /// **'Plan simply. Travel safely.'**
  String get planSimplyTravelSafely;

  /// No description provided for @searchTemplesGhatsHotels.
  ///
  /// In en, this message translates to:
  /// **'Search Temples, ghats, hotels...'**
  String get searchTemplesGhatsHotels;

  /// No description provided for @getYourPlanReadyToday.
  ///
  /// In en, this message translates to:
  /// **'Get your plan ready today.'**
  String get getYourPlanReadyToday;

  /// No description provided for @placeToVisit.
  ///
  /// In en, this message translates to:
  /// **'Place to visit'**
  String get placeToVisit;

  /// No description provided for @mapsLabel.
  ///
  /// In en, this message translates to:
  /// **'Maps'**
  String get mapsLabel;

  /// No description provided for @liveSyncActive.
  ///
  /// In en, this message translates to:
  /// **'Live Sync Active · System Up to Date'**
  String get liveSyncActive;

  /// No description provided for @syncingUpdates.
  ///
  /// In en, this message translates to:
  /// **'Syncing incremental updates...'**
  String get syncingUpdates;

  /// No description provided for @offlineMode.
  ///
  /// In en, this message translates to:
  /// **'Offline Mode · Displaying local SQLite records'**
  String get offlineMode;

  /// No description provided for @selected.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get selected;

  /// No description provided for @latestOfficialAnnouncements.
  ///
  /// In en, this message translates to:
  /// **'Latest Official Announcements'**
  String get latestOfficialAnnouncements;

  /// No description provided for @noOfficialCirculars.
  ///
  /// In en, this message translates to:
  /// **'No official government circulars currently active.'**
  String get noOfficialCirculars;

  /// No description provided for @cachedNoticesOffline.
  ///
  /// In en, this message translates to:
  /// **'Cached official notices available offline'**
  String get cachedNoticesOffline;

  /// No description provided for @readMore.
  ///
  /// In en, this message translates to:
  /// **'Read More →'**
  String get readMore;

  /// No description provided for @officialLabel.
  ///
  /// In en, this message translates to:
  /// **'OFFICIAL'**
  String get officialLabel;

  /// No description provided for @communityLostAndFound.
  ///
  /// In en, this message translates to:
  /// **'Community Lost & found'**
  String get communityLostAndFound;

  /// No description provided for @lastSeenLabel.
  ///
  /// In en, this message translates to:
  /// **'Last seen'**
  String get lastSeenLabel;

  /// No description provided for @reportedLabel.
  ///
  /// In en, this message translates to:
  /// **'Reported'**
  String get reportedLabel;

  /// No description provided for @viewDetails.
  ///
  /// In en, this message translates to:
  /// **'View Details'**
  String get viewDetails;

  /// No description provided for @noActiveCommunityReports.
  ///
  /// In en, this message translates to:
  /// **'No active community reports'**
  String get noActiveCommunityReports;

  /// No description provided for @reportLostPersonOrItem.
  ///
  /// In en, this message translates to:
  /// **'Report a lost person or item →'**
  String get reportLostPersonOrItem;

  /// No description provided for @privateToYou.
  ///
  /// In en, this message translates to:
  /// **'Private to you'**
  String get privateToYou;

  /// No description provided for @statusApprovedPublished.
  ///
  /// In en, this message translates to:
  /// **'Approved & Published in Community Feed'**
  String get statusApprovedPublished;

  /// No description provided for @statusNotApproved.
  ///
  /// In en, this message translates to:
  /// **'Report not approved for public display'**
  String get statusNotApproved;

  /// No description provided for @statusAwaitingVerification.
  ///
  /// In en, this message translates to:
  /// **'Your report is awaiting verification'**
  String get statusAwaitingVerification;

  /// No description provided for @statusWaitingQueued.
  ///
  /// In en, this message translates to:
  /// **'Waiting to upload — queued on this device'**
  String get statusWaitingQueued;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
        'bn',
        'en',
        'gu',
        'hi',
        'kn',
        'ml',
        'mr',
        'te'
      ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'bn':
      return AppLocalizationsBn();
    case 'en':
      return AppLocalizationsEn();
    case 'gu':
      return AppLocalizationsGu();
    case 'hi':
      return AppLocalizationsHi();
    case 'kn':
      return AppLocalizationsKn();
    case 'ml':
      return AppLocalizationsMl();
    case 'mr':
      return AppLocalizationsMr();
    case 'te':
      return AppLocalizationsTe();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
