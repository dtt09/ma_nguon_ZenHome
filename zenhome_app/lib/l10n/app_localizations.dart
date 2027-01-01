import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_vi.dart';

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
    Locale('en'),
    Locale('vi'),
  ];

  /// No description provided for @member_load_error.
  ///
  /// In en, this message translates to:
  /// **'Unable to load members and invitations. Check your connection and try again.'**
  String get member_load_error;

  /// No description provided for @greeting_morning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get greeting_morning;

  /// No description provided for @greeting_afternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get greeting_afternoon;

  /// No description provided for @greeting_evening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get greeting_evening;

  /// No description provided for @my_home.
  ///
  /// In en, this message translates to:
  /// **'My Home'**
  String get my_home;

  /// No description provided for @weather.
  ///
  /// In en, this message translates to:
  /// **'Locating...'**
  String get weather;

  /// No description provided for @room_1.
  ///
  /// In en, this message translates to:
  /// **'Living Room'**
  String get room_1;

  /// No description provided for @room_2.
  ///
  /// In en, this message translates to:
  /// **'Bedroom'**
  String get room_2;

  /// No description provided for @room_3.
  ///
  /// In en, this message translates to:
  /// **'Kitchen'**
  String get room_3;

  /// No description provided for @room_4.
  ///
  /// In en, this message translates to:
  /// **'Outdoor'**
  String get room_4;

  /// No description provided for @room_5.
  ///
  /// In en, this message translates to:
  /// **'Home Office'**
  String get room_5;

  /// No description provided for @room_6.
  ///
  /// In en, this message translates to:
  /// **'Bathroom'**
  String get room_6;

  /// No description provided for @room_7.
  ///
  /// In en, this message translates to:
  /// **'Dining Room'**
  String get room_7;

  /// No description provided for @room_8.
  ///
  /// In en, this message translates to:
  /// **'Altar Room'**
  String get room_8;

  /// No description provided for @room_9.
  ///
  /// In en, this message translates to:
  /// **'Rooftop Terrace'**
  String get room_9;

  /// No description provided for @room_10.
  ///
  /// In en, this message translates to:
  /// **'Hallway & Stairs'**
  String get room_10;

  /// No description provided for @room_11.
  ///
  /// In en, this message translates to:
  /// **'Garage'**
  String get room_11;

  /// No description provided for @custom_room.
  ///
  /// In en, this message translates to:
  /// **'Custom Room'**
  String get custom_room;

  /// No description provided for @device_1.
  ///
  /// In en, this message translates to:
  /// **'Main Light'**
  String get device_1;

  /// No description provided for @device_2.
  ///
  /// In en, this message translates to:
  /// **'Ceiling Fan'**
  String get device_2;

  /// No description provided for @device_3.
  ///
  /// In en, this message translates to:
  /// **'Night Light'**
  String get device_3;

  /// No description provided for @status_on.
  ///
  /// In en, this message translates to:
  /// **'ON'**
  String get status_on;

  /// No description provided for @status_off.
  ///
  /// In en, this message translates to:
  /// **'OFF'**
  String get status_off;

  /// No description provided for @tab_home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tab_home;

  /// No description provided for @show_password.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get show_password;

  /// No description provided for @hide_password.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hide_password;

  /// No description provided for @tab_scene.
  ///
  /// In en, this message translates to:
  /// **'Utilities'**
  String get tab_scene;

  /// No description provided for @tab_settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get tab_settings;

  /// No description provided for @setting_title.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get setting_title;

  /// No description provided for @theme_mode.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme_mode;

  /// No description provided for @theme_system.
  ///
  /// In en, this message translates to:
  /// **'System (Auto)'**
  String get theme_system;

  /// No description provided for @theme_light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get theme_light;

  /// No description provided for @theme_dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get theme_dark;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @profile_title.
  ///
  /// In en, this message translates to:
  /// **'My Profile'**
  String get profile_title;

  /// No description provided for @family_members.
  ///
  /// In en, this message translates to:
  /// **'Family Members'**
  String get family_members;

  /// No description provided for @setup_wifi.
  ///
  /// In en, this message translates to:
  /// **'Setup Device Wi-Fi'**
  String get setup_wifi;

  /// No description provided for @tech_area.
  ///
  /// In en, this message translates to:
  /// **'Technical Area'**
  String get tech_area;

  /// No description provided for @btn_logout.
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get btn_logout;

  /// No description provided for @general_settings.
  ///
  /// In en, this message translates to:
  /// **'General Settings'**
  String get general_settings;

  /// No description provided for @system_settings.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system_settings;

  /// No description provided for @update_avatar.
  ///
  /// In en, this message translates to:
  /// **'Update Avatar'**
  String get update_avatar;

  /// No description provided for @enter_image_url.
  ///
  /// In en, this message translates to:
  /// **'Enter image URL...'**
  String get enter_image_url;

  /// No description provided for @btn_save_image.
  ///
  /// In en, this message translates to:
  /// **'Save Image'**
  String get btn_save_image;

  /// No description provided for @basic_info.
  ///
  /// In en, this message translates to:
  /// **'Basic Information'**
  String get basic_info;

  /// No description provided for @display_name.
  ///
  /// In en, this message translates to:
  /// **'Display Name'**
  String get display_name;

  /// No description provided for @change_password.
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get change_password;

  /// No description provided for @old_password.
  ///
  /// In en, this message translates to:
  /// **'Current Password'**
  String get old_password;

  /// No description provided for @new_password.
  ///
  /// In en, this message translates to:
  /// **'New Password'**
  String get new_password;

  /// No description provided for @confirm_new_password.
  ///
  /// In en, this message translates to:
  /// **'Confirm New Password'**
  String get confirm_new_password;

  /// No description provided for @btn_save_changes.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get btn_save_changes;

  /// No description provided for @err_empty_old_pass.
  ///
  /// In en, this message translates to:
  /// **'Please enter current password!'**
  String get err_empty_old_pass;

  /// No description provided for @err_short_new_pass.
  ///
  /// In en, this message translates to:
  /// **'New password must be at least 6 characters!'**
  String get err_short_new_pass;

  /// No description provided for @err_wrong_old_pass.
  ///
  /// In en, this message translates to:
  /// **'Incorrect current password!'**
  String get err_wrong_old_pass;

  /// No description provided for @msg_avatar_updated.
  ///
  /// In en, this message translates to:
  /// **'Avatar updated successfully!'**
  String get msg_avatar_updated;

  /// No description provided for @msg_profile_updated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated successfully!'**
  String get msg_profile_updated;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @login_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Control your devices and check on your home.'**
  String get login_subtitle;

  /// No description provided for @email_label.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get email_label;

  /// No description provided for @password_label.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password_label;

  /// No description provided for @forgot_password.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgot_password;

  /// No description provided for @btn_login.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get btn_login;

  /// No description provided for @or_divider.
  ///
  /// In en, this message translates to:
  /// **'OR'**
  String get or_divider;

  /// No description provided for @continue_with_google.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continue_with_google;

  /// No description provided for @no_account.
  ///
  /// In en, this message translates to:
  /// **'Don\'t have an account?'**
  String get no_account;

  /// No description provided for @register.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get register;

  /// No description provided for @register_prompt.
  ///
  /// In en, this message translates to:
  /// **'This email does not seem to be registered. Do you want to create a new account?'**
  String get register_prompt;

  /// No description provided for @register_title.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get register_title;

  /// No description provided for @register_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Your home, your rules.'**
  String get register_subtitle;

  /// No description provided for @btn_register.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get btn_register;

  /// No description provided for @have_account.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get have_account;

  /// No description provided for @security_title.
  ///
  /// In en, this message translates to:
  /// **'Account Security'**
  String get security_title;

  /// No description provided for @connecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting:'**
  String get connecting;

  /// No description provided for @google_pass_msg.
  ///
  /// In en, this message translates to:
  /// **'Even with Google, you need to set a password for secure management.'**
  String get google_pass_msg;

  /// No description provided for @create_password.
  ///
  /// In en, this message translates to:
  /// **'Create password'**
  String get create_password;

  /// No description provided for @confirm_password.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirm_password;

  /// No description provided for @btn_confirm_enter.
  ///
  /// In en, this message translates to:
  /// **'Confirm & Enter'**
  String get btn_confirm_enter;

  /// No description provided for @btn_continue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get btn_continue;

  /// No description provided for @forgot_desc.
  ///
  /// In en, this message translates to:
  /// **'Enter your email, we will send a link to reset your password.'**
  String get forgot_desc;

  /// No description provided for @send_reset_link.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get send_reset_link;

  /// No description provided for @err_invalid_login.
  ///
  /// In en, this message translates to:
  /// **'Invalid email or password!'**
  String get err_invalid_login;

  /// No description provided for @err_generic.
  ///
  /// In en, this message translates to:
  /// **'An error occurred, please try again!'**
  String get err_generic;

  /// No description provided for @msg_reset_link_sent.
  ///
  /// In en, this message translates to:
  /// **'Reset link sent. Please check your email!'**
  String get msg_reset_link_sent;

  /// No description provided for @err_email_req.
  ///
  /// In en, this message translates to:
  /// **'Please enter your email!'**
  String get err_email_req;

  /// No description provided for @scene_title.
  ///
  /// In en, this message translates to:
  /// **'Smart Scenes'**
  String get scene_title;

  /// No description provided for @scene_empty.
  ///
  /// In en, this message translates to:
  /// **'No scenes available'**
  String get scene_empty;

  /// No description provided for @scene_leave.
  ///
  /// In en, this message translates to:
  /// **'Leave Home'**
  String get scene_leave;

  /// No description provided for @scene_home.
  ///
  /// In en, this message translates to:
  /// **'Arrive Home'**
  String get scene_home;

  /// No description provided for @scene_sleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep Mode'**
  String get scene_sleep;

  /// No description provided for @tip_scene.
  ///
  /// In en, this message translates to:
  /// **'💡 Tip: Long press a Scene to reorder'**
  String get tip_scene;

  /// No description provided for @scene_options.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get scene_options;

  /// No description provided for @scene_edit.
  ///
  /// In en, this message translates to:
  /// **'Edit Scene'**
  String get scene_edit;

  /// No description provided for @scene_delete.
  ///
  /// In en, this message translates to:
  /// **'Delete Scene'**
  String get scene_delete;

  /// No description provided for @scene_activated.
  ///
  /// In en, this message translates to:
  /// **'Activated:'**
  String get scene_activated;

  /// No description provided for @scene_create.
  ///
  /// In en, this message translates to:
  /// **'Create New Scene'**
  String get scene_create;

  /// No description provided for @scene_name_hint.
  ///
  /// In en, this message translates to:
  /// **'Scene Name (e.g., Movie Time)'**
  String get scene_name_hint;

  /// No description provided for @select_icon.
  ///
  /// In en, this message translates to:
  /// **'Select Icon'**
  String get select_icon;

  /// No description provided for @set_actions.
  ///
  /// In en, this message translates to:
  /// **'Set Actions'**
  String get set_actions;

  /// No description provided for @action_ignore.
  ///
  /// In en, this message translates to:
  /// **'Ignore'**
  String get action_ignore;

  /// No description provided for @action_on.
  ///
  /// In en, this message translates to:
  /// **'ON'**
  String get action_on;

  /// No description provided for @action_off.
  ///
  /// In en, this message translates to:
  /// **'OFF'**
  String get action_off;

  /// No description provided for @btn_save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get btn_save;

  /// No description provided for @err_empty_name.
  ///
  /// In en, this message translates to:
  /// **'⚠️ Please enter a scene name!'**
  String get err_empty_name;

  /// No description provided for @err_no_action.
  ///
  /// In en, this message translates to:
  /// **'⚠️ You must set ON/OFF for at least 1 device!'**
  String get err_no_action;

  /// No description provided for @msg_saved_title.
  ///
  /// In en, this message translates to:
  /// **'Saved Successfully'**
  String get msg_saved_title;

  /// No description provided for @msg_saved_desc.
  ///
  /// In en, this message translates to:
  /// **'Scene configuration has been saved.'**
  String get msg_saved_desc;

  /// No description provided for @timer_title.
  ///
  /// In en, this message translates to:
  /// **'Timer'**
  String get timer_title;

  /// No description provided for @timer_action_off.
  ///
  /// In en, this message translates to:
  /// **'Turn OFF after'**
  String get timer_action_off;

  /// No description provided for @timer_action_on.
  ///
  /// In en, this message translates to:
  /// **'Turn ON after'**
  String get timer_action_on;

  /// No description provided for @state_currently_on.
  ///
  /// In en, this message translates to:
  /// **'Currently ON'**
  String get state_currently_on;

  /// No description provided for @state_currently_off.
  ///
  /// In en, this message translates to:
  /// **'Currently OFF'**
  String get state_currently_off;

  /// No description provided for @timer_start.
  ///
  /// In en, this message translates to:
  /// **'Start Timer'**
  String get timer_start;

  /// No description provided for @timer_history.
  ///
  /// In en, this message translates to:
  /// **'Timer History'**
  String get timer_history;

  /// No description provided for @clear_history.
  ///
  /// In en, this message translates to:
  /// **'Clear History'**
  String get clear_history;

  /// No description provided for @canceled.
  ///
  /// In en, this message translates to:
  /// **'Canceled'**
  String get canceled;

  /// No description provided for @cancel_cmd.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel_cmd;

  /// No description provided for @minutes.
  ///
  /// In en, this message translates to:
  /// **'minutes'**
  String get minutes;

  /// No description provided for @hours.
  ///
  /// In en, this message translates to:
  /// **'hours'**
  String get hours;

  /// No description provided for @hours_label.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get hours_label;

  /// No description provided for @minutes_label.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get minutes_label;

  /// No description provided for @schedule_title.
  ///
  /// In en, this message translates to:
  /// **'Schedules'**
  String get schedule_title;

  /// No description provided for @schedule_empty.
  ///
  /// In en, this message translates to:
  /// **'No schedules yet'**
  String get schedule_empty;

  /// No description provided for @schedule_add.
  ///
  /// In en, this message translates to:
  /// **'Add schedule'**
  String get schedule_add;

  /// No description provided for @schedule_edit.
  ///
  /// In en, this message translates to:
  /// **'Edit schedule'**
  String get schedule_edit;

  /// No description provided for @schedule_turn_on.
  ///
  /// In en, this message translates to:
  /// **'TURN ON AT'**
  String get schedule_turn_on;

  /// No description provided for @schedule_turn_off.
  ///
  /// In en, this message translates to:
  /// **'TURN OFF AT'**
  String get schedule_turn_off;

  /// No description provided for @schedule_repeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat on'**
  String get schedule_repeat;

  /// No description provided for @schedule_save.
  ///
  /// In en, this message translates to:
  /// **'Save schedule'**
  String get schedule_save;

  /// No description provided for @err_select_day.
  ///
  /// In en, this message translates to:
  /// **'Select at least one day.'**
  String get err_select_day;

  /// No description provided for @err_conflict.
  ///
  /// In en, this message translates to:
  /// **'⚠️ Time conflict with an existing schedule!'**
  String get err_conflict;

  /// No description provided for @msg_schedule_saved.
  ///
  /// In en, this message translates to:
  /// **'Schedule saved successfully'**
  String get msg_schedule_saved;

  /// No description provided for @mon.
  ///
  /// In en, this message translates to:
  /// **'Mo'**
  String get mon;

  /// No description provided for @tue.
  ///
  /// In en, this message translates to:
  /// **'Tu'**
  String get tue;

  /// No description provided for @wed.
  ///
  /// In en, this message translates to:
  /// **'We'**
  String get wed;

  /// No description provided for @thu.
  ///
  /// In en, this message translates to:
  /// **'Th'**
  String get thu;

  /// No description provided for @fri.
  ///
  /// In en, this message translates to:
  /// **'Fr'**
  String get fri;

  /// No description provided for @sat.
  ///
  /// In en, this message translates to:
  /// **'Sa'**
  String get sat;

  /// No description provided for @sun.
  ///
  /// In en, this message translates to:
  /// **'Su'**
  String get sun;

  /// No description provided for @msg_deleted_title.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get msg_deleted_title;

  /// No description provided for @msg_schedule_deleted_desc.
  ///
  /// In en, this message translates to:
  /// **'Schedule has been removed from the system.'**
  String get msg_schedule_deleted_desc;

  /// No description provided for @status_connected.
  ///
  /// In en, this message translates to:
  /// **'Home Connected'**
  String get status_connected;

  /// No description provided for @status_disconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get status_disconnected;

  /// No description provided for @status_reconnect.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get status_reconnect;

  /// No description provided for @msg_reconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting to server...'**
  String get msg_reconnecting;

  /// No description provided for @temp_indoor.
  ///
  /// In en, this message translates to:
  /// **'Indoor'**
  String get temp_indoor;

  /// No description provided for @temp_outdoor.
  ///
  /// In en, this message translates to:
  /// **'Outdoor'**
  String get temp_outdoor;

  /// No description provided for @fetching_gps.
  ///
  /// In en, this message translates to:
  /// **'Locating...'**
  String get fetching_gps;

  /// No description provided for @toast_success.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get toast_success;

  /// No description provided for @toast_error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get toast_error;

  /// No description provided for @toast_turn_on.
  ///
  /// In en, this message translates to:
  /// **'Device turned ON!'**
  String get toast_turn_on;

  /// No description provided for @toast_turn_off.
  ///
  /// In en, this message translates to:
  /// **'Device turned OFF!'**
  String get toast_turn_off;

  /// No description provided for @toast_mqtt_wait.
  ///
  /// In en, this message translates to:
  /// **'Please wait, connecting to network!'**
  String get toast_mqtt_wait;

  /// No description provided for @toast_activated.
  ///
  /// In en, this message translates to:
  /// **'Scene activated'**
  String get toast_activated;

  /// No description provided for @toast_sys_report.
  ///
  /// In en, this message translates to:
  /// **'System Report'**
  String get toast_sys_report;

  /// No description provided for @toast_timer_title.
  ///
  /// In en, this message translates to:
  /// **'Timer'**
  String get toast_timer_title;

  /// No description provided for @toast_timer_set.
  ///
  /// In en, this message translates to:
  /// **'Timer set successfully!'**
  String get toast_timer_set;

  /// No description provided for @toast_timer_cancel.
  ///
  /// In en, this message translates to:
  /// **'Timer canceled!'**
  String get toast_timer_cancel;

  /// No description provided for @app_title.
  ///
  /// In en, this message translates to:
  /// **'Zen Home'**
  String get app_title;

  /// No description provided for @no_device.
  ///
  /// In en, this message translates to:
  /// **'No devices available.'**
  String get no_device;

  /// No description provided for @gps_disabled.
  ///
  /// In en, this message translates to:
  /// **'GPS is disabled'**
  String get gps_disabled;

  /// No description provided for @gps_denied.
  ///
  /// In en, this message translates to:
  /// **'GPS permission denied'**
  String get gps_denied;

  /// No description provided for @gps_unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown location'**
  String get gps_unknown;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @confirm_title.
  ///
  /// In en, this message translates to:
  /// **'Confirmation'**
  String get confirm_title;

  /// No description provided for @confirm_delete_timer.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to cancel this timer?'**
  String get confirm_delete_timer;

  /// No description provided for @confirm_delete_schedule.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this schedule?'**
  String get confirm_delete_schedule;

  /// No description provided for @btn_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get btn_cancel;

  /// No description provided for @btn_delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get btn_delete;

  /// No description provided for @hard_disconnect_title.
  ///
  /// In en, this message translates to:
  /// **'Connection Lost'**
  String get hard_disconnect_title;

  /// No description provided for @hard_disconnect_desc.
  ///
  /// In en, this message translates to:
  /// **'The connection timed out. Please check your network and try again.'**
  String get hard_disconnect_desc;

  /// No description provided for @btn_retry.
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get btn_retry;

  /// No description provided for @admin_login_title.
  ///
  /// In en, this message translates to:
  /// **'Technical settings'**
  String get admin_login_title;

  /// No description provided for @admin_login_desc.
  ///
  /// In en, this message translates to:
  /// **'Enter the Hub administrator password'**
  String get admin_login_desc;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @admin_pass_incorrect.
  ///
  /// In en, this message translates to:
  /// **'Incorrect password. Check it and try again.'**
  String get admin_pass_incorrect;

  /// No description provided for @btn_confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get btn_confirm;

  /// No description provided for @admin_mapping_title.
  ///
  /// In en, this message translates to:
  /// **'Relay management'**
  String get admin_mapping_title;

  /// No description provided for @tooltip_save_sync.
  ///
  /// In en, this message translates to:
  /// **'Save & Sync'**
  String get tooltip_save_sync;

  /// No description provided for @btn_add_device.
  ///
  /// In en, this message translates to:
  /// **'Add device'**
  String get btn_add_device;

  /// No description provided for @edit_relay.
  ///
  /// In en, this message translates to:
  /// **'Edit Relay'**
  String get edit_relay;

  /// No description provided for @add_relay.
  ///
  /// In en, this message translates to:
  /// **'Add New Relay'**
  String get add_relay;

  /// No description provided for @dev_id_hint.
  ///
  /// In en, this message translates to:
  /// **'Device ID (e.g., relay_1)'**
  String get dev_id_hint;

  /// No description provided for @dev_name_hint.
  ///
  /// In en, this message translates to:
  /// **'Display Name (e.g., Main Light)'**
  String get dev_name_hint;

  /// No description provided for @gpio_hint.
  ///
  /// In en, this message translates to:
  /// **'GPIO Pin on ESP32 (e.g., 4)'**
  String get gpio_hint;

  /// No description provided for @room_hint.
  ///
  /// In en, this message translates to:
  /// **'Assign to Room'**
  String get room_hint;

  /// No description provided for @choose_icon.
  ///
  /// In en, this message translates to:
  /// **'Choose an icon'**
  String get choose_icon;

  /// No description provided for @btn_update.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get btn_update;

  /// No description provided for @err_empty_field.
  ///
  /// In en, this message translates to:
  /// **'Complete this field.'**
  String get err_empty_field;

  /// No description provided for @err_need_device.
  ///
  /// In en, this message translates to:
  /// **'At least 1 device is required!'**
  String get err_need_device;

  /// No description provided for @msg_sync_offline.
  ///
  /// In en, this message translates to:
  /// **'Cloud not connected, saved offline!'**
  String get msg_sync_offline;

  /// No description provided for @wifi_setup_title.
  ///
  /// In en, this message translates to:
  /// **'Set up Hub'**
  String get wifi_setup_title;

  /// No description provided for @wifi_setup_desc.
  ///
  /// In en, this message translates to:
  /// **'Please connect your phone to the \"ZenHome_Setup\" Wi-Fi network emitted by the device.'**
  String get wifi_setup_desc;

  /// No description provided for @wifi_ssid.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi name (SSID)'**
  String get wifi_ssid;

  /// No description provided for @wifi_ssid_hint.
  ///
  /// In en, this message translates to:
  /// **'Enter or select a network'**
  String get wifi_ssid_hint;

  /// No description provided for @wifi_pass.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi password'**
  String get wifi_pass;

  /// No description provided for @wifi_pass_hint.
  ///
  /// In en, this message translates to:
  /// **'Leave blank for an open network'**
  String get wifi_pass_hint;

  /// No description provided for @admin_pass_opt.
  ///
  /// In en, this message translates to:
  /// **'Admin Password (Optional)'**
  String get admin_pass_opt;

  /// No description provided for @admin_pass_hint.
  ///
  /// In en, this message translates to:
  /// **'Enter the administrator password'**
  String get admin_pass_hint;

  /// No description provided for @confirm_admin_pass.
  ///
  /// In en, this message translates to:
  /// **'Confirm admin password'**
  String get confirm_admin_pass;

  /// No description provided for @confirm_admin_pass_hint.
  ///
  /// In en, this message translates to:
  /// **'Re-enter admin password'**
  String get confirm_admin_pass_hint;

  /// No description provided for @mqtt_server_address.
  ///
  /// In en, this message translates to:
  /// **'MQTT server'**
  String get mqtt_server_address;

  /// No description provided for @mqtt_server_hint.
  ///
  /// In en, this message translates to:
  /// **'e164fa...hivemq.cloud'**
  String get mqtt_server_hint;

  /// No description provided for @btn_pump_config.
  ///
  /// In en, this message translates to:
  /// **'Push Configuration to Device'**
  String get btn_pump_config;

  /// No description provided for @add_new_member.
  ///
  /// In en, this message translates to:
  /// **'Add a member'**
  String get add_new_member;

  /// No description provided for @email_receiver_hint.
  ///
  /// In en, this message translates to:
  /// **'Enter recipient Email'**
  String get email_receiver_hint;

  /// No description provided for @linked_list.
  ///
  /// In en, this message translates to:
  /// **'Linked members'**
  String get linked_list;

  /// No description provided for @empty_member.
  ///
  /// In en, this message translates to:
  /// **'No members found.'**
  String get empty_member;

  /// No description provided for @new_invite.
  ///
  /// In en, this message translates to:
  /// **'Home invitations'**
  String get new_invite;

  /// No description provided for @invite_desc.
  ///
  /// In en, this message translates to:
  /// **'Invited you to co-manage home'**
  String get invite_desc;

  /// No description provided for @err_invalid_email.
  ///
  /// In en, this message translates to:
  /// **'Invalid Email!'**
  String get err_invalid_email;

  /// No description provided for @err_self_invite.
  ///
  /// In en, this message translates to:
  /// **'Cannot invite yourself!'**
  String get err_self_invite;

  /// No description provided for @err_pass_mismatch.
  ///
  /// In en, this message translates to:
  /// **'The two passwords do not match.'**
  String get err_pass_mismatch;

  /// No description provided for @msg_send_success.
  ///
  /// In en, this message translates to:
  /// **'Authorization sent to'**
  String get msg_send_success;

  /// No description provided for @invite_title.
  ///
  /// In en, this message translates to:
  /// **'Home Invitation'**
  String get invite_title;

  /// No description provided for @invite_body.
  ///
  /// In en, this message translates to:
  /// **'has invited you to join and control their home. Open the app to respond!'**
  String get invite_body;

  /// No description provided for @msg_processing.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get msg_processing;

  /// No description provided for @msg_syncing_home.
  ///
  /// In en, this message translates to:
  /// **'Syncing home data from'**
  String get msg_syncing_home;

  /// No description provided for @msg_sync_success.
  ///
  /// In en, this message translates to:
  /// **'Sync complete! Welcome to the new home.'**
  String get msg_sync_success;

  /// No description provided for @msg_reject_success.
  ///
  /// In en, this message translates to:
  /// **'Declined invitation from'**
  String get msg_reject_success;

  /// No description provided for @msg_revoke_success.
  ///
  /// In en, this message translates to:
  /// **'Revoked access of'**
  String get msg_revoke_success;

  /// No description provided for @msg_confirm_revoke.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to revoke access of\n\n{email}\n\nThis person will be immediately removed from the home.'**
  String msg_confirm_revoke(String email);

  /// No description provided for @btn_revoke.
  ///
  /// In en, this message translates to:
  /// **'Revoke Access'**
  String get btn_revoke;

  /// No description provided for @err_wifi_empty.
  ///
  /// In en, this message translates to:
  /// **'Enter your home Wi-Fi name.'**
  String get err_wifi_empty;

  /// No description provided for @msg_pump_success.
  ///
  /// In en, this message translates to:
  /// **'Configuration pushed to device successfully!'**
  String get msg_pump_success;

  /// No description provided for @err_pump_fail.
  ///
  /// In en, this message translates to:
  /// **'Device not found, make sure you are connected to its Wi-Fi!'**
  String get err_pump_fail;

  /// No description provided for @mqtt_user.
  ///
  /// In en, this message translates to:
  /// **'MQTT username'**
  String get mqtt_user;

  /// No description provided for @mqtt_user_hint.
  ///
  /// In en, this message translates to:
  /// **'Enter your MQTT username'**
  String get mqtt_user_hint;

  /// No description provided for @mqtt_pass.
  ///
  /// In en, this message translates to:
  /// **'MQTT password'**
  String get mqtt_pass;

  /// No description provided for @mqtt_pass_hint.
  ///
  /// In en, this message translates to:
  /// **'Enter your MQTT password'**
  String get mqtt_pass_hint;

  /// No description provided for @onboarding_title_1.
  ///
  /// In en, this message translates to:
  /// **'Your home at a glance'**
  String get onboarding_title_1;

  /// No description provided for @onboarding_desc_1.
  ///
  /// In en, this message translates to:
  /// **'Choose a room to see what’s on, then tap a device to control it.'**
  String get onboarding_desc_1;

  /// No description provided for @onboarding_title_2.
  ///
  /// In en, this message translates to:
  /// **'Plan your daily routines'**
  String get onboarding_title_2;

  /// No description provided for @onboarding_desc_2.
  ///
  /// In en, this message translates to:
  /// **'Schedule the lights for the morning or turn off several devices together at bedtime.'**
  String get onboarding_desc_2;

  /// No description provided for @onboarding_title_3.
  ///
  /// In en, this message translates to:
  /// **'Stay informed'**
  String get onboarding_title_3;

  /// No description provided for @onboarding_desc_3.
  ///
  /// In en, this message translates to:
  /// **'Get important alerts and review changes to your home in order.'**
  String get onboarding_desc_3;

  /// No description provided for @btn_get_started.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get btn_get_started;

  /// No description provided for @btn_next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get btn_next;

  /// No description provided for @btn_skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get btn_skip;

  /// No description provided for @notification_history_title.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notification_history_title;

  /// No description provided for @no_notifications.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet.'**
  String get no_notifications;

  /// No description provided for @clear_all.
  ///
  /// In en, this message translates to:
  /// **'Clear All'**
  String get clear_all;

  /// No description provided for @logout_confirm_desc.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to log out?'**
  String get logout_confirm_desc;

  /// No description provided for @clear_history_confirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to clear all notification history?'**
  String get clear_history_confirm;

  /// No description provided for @btn_yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get btn_yes;

  /// No description provided for @btn_no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get btn_no;

  /// No description provided for @msg_kicked.
  ///
  /// In en, this message translates to:
  /// **'Your access has been revoked by the owner!'**
  String get msg_kicked;

  /// No description provided for @home_of.
  ///
  /// In en, this message translates to:
  /// **'Home of'**
  String get home_of;

  /// No description provided for @my_home_default.
  ///
  /// In en, this message translates to:
  /// **'My Home'**
  String get my_home_default;

  /// No description provided for @err_firebase_weak_password.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters with uppercase and lowercase letters, a number and a symbol.'**
  String get err_firebase_weak_password;

  /// No description provided for @err_firebase_email_in_use.
  ///
  /// In en, this message translates to:
  /// **'Email is already in use!'**
  String get err_firebase_email_in_use;

  /// No description provided for @err_firebase_invalid_email.
  ///
  /// In en, this message translates to:
  /// **'Invalid Email format!'**
  String get err_firebase_invalid_email;

  /// No description provided for @default_device_name.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get default_device_name;

  /// No description provided for @device_mapping_info.
  ///
  /// In en, this message translates to:
  /// **'ID: {id} | GPIO {pin}'**
  String device_mapping_info(String id, String pin);

  /// No description provided for @status_waiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get status_waiting;

  /// No description provided for @notification_channel_desc.
  ///
  /// In en, this message translates to:
  /// **'Notification channel for Zen Home'**
  String get notification_channel_desc;

  /// No description provided for @notification_channel_name.
  ///
  /// In en, this message translates to:
  /// **'Zen Home Notifications'**
  String get notification_channel_name;

  /// No description provided for @err_user_not_found.
  ///
  /// In en, this message translates to:
  /// **'Account does not exist in the system. Please check again.'**
  String get err_user_not_found;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @important.
  ///
  /// In en, this message translates to:
  /// **'Important'**
  String get important;

  /// No description provided for @schedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get schedule;

  /// No description provided for @timer.
  ///
  /// In en, this message translates to:
  /// **'Timer'**
  String get timer;

  /// No description provided for @action.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get action;

  /// No description provided for @other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get other;

  /// No description provided for @splash_subtitle.
  ///
  /// In en, this message translates to:
  /// **'One touch, all-day comfort.'**
  String get splash_subtitle;

  /// No description provided for @scenes_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Select a scene to quickly trigger a set of actions.'**
  String get scenes_subtitle;

  /// No description provided for @share_with_all.
  ///
  /// In en, this message translates to:
  /// **'Share with everyone?'**
  String get share_with_all;

  /// No description provided for @shared.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get shared;

  /// No description provided for @private.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get private;

  /// No description provided for @switch_home.
  ///
  /// In en, this message translates to:
  /// **'Switch Home'**
  String get switch_home;

  /// No description provided for @no_home_to_switch.
  ///
  /// In en, this message translates to:
  /// **'No home available to switch'**
  String get no_home_to_switch;

  /// No description provided for @select_device.
  ///
  /// In en, this message translates to:
  /// **'Select device'**
  String get select_device;

  /// No description provided for @welcome_back.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcome_back;

  /// No description provided for @use_other_account.
  ///
  /// In en, this message translates to:
  /// **'Use another account'**
  String get use_other_account;

  /// No description provided for @verify_email_title.
  ///
  /// In en, this message translates to:
  /// **'Email Verification'**
  String get verify_email_title;

  /// No description provided for @verify_email_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Please enter the 6-digit OTP code sent to your email.'**
  String get verify_email_subtitle;

  /// No description provided for @enter_otp.
  ///
  /// In en, this message translates to:
  /// **'Enter OTP'**
  String get enter_otp;

  /// No description provided for @didnt_receive_code.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t receive code?'**
  String get didnt_receive_code;

  /// No description provided for @resend.
  ///
  /// In en, this message translates to:
  /// **'Resend'**
  String get resend;

  /// No description provided for @btn_verify.
  ///
  /// In en, this message translates to:
  /// **'Verify & Login'**
  String get btn_verify;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Processing...'**
  String get loading;

  /// No description provided for @phone_number.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phone_number;

  /// No description provided for @register_now.
  ///
  /// In en, this message translates to:
  /// **'Register now'**
  String get register_now;

  /// No description provided for @err_empty_phone_forgot.
  ///
  /// In en, this message translates to:
  /// **'Enter your registered email or phone number.'**
  String get err_empty_phone_forgot;

  /// No description provided for @err_phone_not_registered.
  ///
  /// In en, this message translates to:
  /// **'This phone number is not registered!'**
  String get err_phone_not_registered;

  /// No description provided for @err_send_otp.
  ///
  /// In en, this message translates to:
  /// **'Error sending OTP'**
  String get err_send_otp;

  /// No description provided for @register_account.
  ///
  /// In en, this message translates to:
  /// **'Register Account'**
  String get register_account;

  /// No description provided for @enter_phone_continue.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number to continue'**
  String get enter_phone_continue;

  /// No description provided for @err_phone_already_registered.
  ///
  /// In en, this message translates to:
  /// **'This phone number is already registered!'**
  String get err_phone_already_registered;

  /// No description provided for @send_otp.
  ///
  /// In en, this message translates to:
  /// **'Send OTP'**
  String get send_otp;

  /// No description provided for @verify_otp.
  ///
  /// In en, this message translates to:
  /// **'Enter verification code'**
  String get verify_otp;

  /// No description provided for @otp_sent_to.
  ///
  /// In en, this message translates to:
  /// **'A code was sent to'**
  String get otp_sent_to;

  /// No description provided for @enter_6_digit_otp.
  ///
  /// In en, this message translates to:
  /// **'Enter the six digits in the message.'**
  String get enter_6_digit_otp;

  /// No description provided for @did_not_receive_otp.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t receive the code?'**
  String get did_not_receive_otp;

  /// No description provided for @resend_otp.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get resend_otp;

  /// No description provided for @resend_otp_in.
  ///
  /// In en, this message translates to:
  /// **'Resend in {seconds}'**
  String resend_otp_in(String seconds);

  /// No description provided for @btn_verify_otp.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get btn_verify_otp;

  /// No description provided for @err_invalid_otp.
  ///
  /// In en, this message translates to:
  /// **'Incorrect or expired code. Check the code and try again.'**
  String get err_invalid_otp;

  /// No description provided for @create_account.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get create_account;

  /// No description provided for @complete_info.
  ///
  /// In en, this message translates to:
  /// **'Enter your details to get started with ZenHome.'**
  String get complete_info;

  /// No description provided for @username_label.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username_label;

  /// No description provided for @username_hint.
  ///
  /// In en, this message translates to:
  /// **'Example: thuat-dev-01'**
  String get username_hint;

  /// No description provided for @err_invalid_username.
  ///
  /// In en, this message translates to:
  /// **'Use letters without accents, numbers, hyphens or underscores.'**
  String get err_invalid_username;

  /// No description provided for @err_username_in_use.
  ///
  /// In en, this message translates to:
  /// **'This username is already in use. Please choose another one!'**
  String get err_username_in_use;

  /// No description provided for @err_phone_pass_conflict.
  ///
  /// In en, this message translates to:
  /// **'This phone number is already registered and you entered the wrong password.'**
  String get err_phone_pass_conflict;

  /// No description provided for @forgot_password_desc.
  ///
  /// In en, this message translates to:
  /// **'Enter your registered email or phone number to reset your password.'**
  String get forgot_password_desc;

  /// No description provided for @reset_password_title.
  ///
  /// In en, this message translates to:
  /// **'Reset Password'**
  String get reset_password_title;

  /// No description provided for @reset_password_desc.
  ///
  /// In en, this message translates to:
  /// **'Enter a new password for your account.'**
  String get reset_password_desc;

  /// No description provided for @update_password.
  ///
  /// In en, this message translates to:
  /// **'Update Password'**
  String get update_password;

  /// No description provided for @password_updated_success.
  ///
  /// In en, this message translates to:
  /// **'Password updated successfully!'**
  String get password_updated_success;

  /// No description provided for @phone_or_email.
  ///
  /// In en, this message translates to:
  /// **'Email or phone number'**
  String get phone_or_email;

  /// No description provided for @err_not_linked_esp32.
  ///
  /// In en, this message translates to:
  /// **'The account is not linked to any ESP32 device.'**
  String get err_not_linked_esp32;

  /// No description provided for @btn_link_now.
  ///
  /// In en, this message translates to:
  /// **'Link now'**
  String get btn_link_now;

  /// No description provided for @account_not_registered.
  ///
  /// In en, this message translates to:
  /// **'Account not registered'**
  String get account_not_registered;

  /// No description provided for @ask_register_google.
  ///
  /// In en, this message translates to:
  /// **'This account is not registered. Do you want to register an account with {email}?'**
  String ask_register_google(String email);

  /// No description provided for @req_min_length.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get req_min_length;

  /// No description provided for @req_uppercase.
  ///
  /// In en, this message translates to:
  /// **'Uppercase letter'**
  String get req_uppercase;

  /// No description provided for @req_lowercase.
  ///
  /// In en, this message translates to:
  /// **'Lowercase letter'**
  String get req_lowercase;

  /// No description provided for @req_number.
  ///
  /// In en, this message translates to:
  /// **'Number'**
  String get req_number;

  /// No description provided for @req_special_char.
  ///
  /// In en, this message translates to:
  /// **'A symbol, such as ! @ #'**
  String get req_special_char;

  /// No description provided for @or_login_with.
  ///
  /// In en, this message translates to:
  /// **'Or continue with'**
  String get or_login_with;

  /// No description provided for @msg_otp_resent.
  ///
  /// In en, this message translates to:
  /// **'OTP code resent!'**
  String get msg_otp_resent;

  /// No description provided for @menu_account_info.
  ///
  /// In en, this message translates to:
  /// **'Account Information'**
  String get menu_account_info;

  /// No description provided for @menu_change_password.
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get menu_change_password;

  /// No description provided for @menu_logged_devices.
  ///
  /// In en, this message translates to:
  /// **'Logged-in Devices'**
  String get menu_logged_devices;

  /// No description provided for @menu_linked_accounts.
  ///
  /// In en, this message translates to:
  /// **'Linked Accounts'**
  String get menu_linked_accounts;

  /// No description provided for @menu_delete_account.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get menu_delete_account;

  /// No description provided for @msg_confirm_delete_account.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete your account? Data cannot be recovered.'**
  String get msg_confirm_delete_account;

  /// No description provided for @title_linked_accounts.
  ///
  /// In en, this message translates to:
  /// **'Linked Accounts'**
  String get title_linked_accounts;

  /// No description provided for @title_logged_devices.
  ///
  /// In en, this message translates to:
  /// **'Active Devices'**
  String get title_logged_devices;

  /// No description provided for @msg_no_other_devices.
  ///
  /// In en, this message translates to:
  /// **'No other devices are currently logged in.'**
  String get msg_no_other_devices;

  /// No description provided for @btn_unlink.
  ///
  /// In en, this message translates to:
  /// **'Unlink'**
  String get btn_unlink;

  /// No description provided for @btn_link.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get btn_link;

  /// No description provided for @security_alert_title.
  ///
  /// In en, this message translates to:
  /// **'Security Alert'**
  String get security_alert_title;

  /// No description provided for @new_login_msg.
  ///
  /// In en, this message translates to:
  /// **'A new device ({deviceName}) just logged into your account from {location}.'**
  String new_login_msg(String deviceName, String location);

  /// No description provided for @trust_req_title.
  ///
  /// In en, this message translates to:
  /// **'Trust Request'**
  String get trust_req_title;

  /// No description provided for @trust_req_msg.
  ///
  /// In en, this message translates to:
  /// **'Device \"{deviceName}\" is requesting Trusted access. Do you allow?'**
  String trust_req_msg(String deviceName);

  /// No description provided for @btn_refuse.
  ///
  /// In en, this message translates to:
  /// **'Refuse'**
  String get btn_refuse;

  /// No description provided for @btn_agree.
  ///
  /// In en, this message translates to:
  /// **'Agree'**
  String get btn_agree;

  /// No description provided for @msg_success_title.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get msg_success_title;

  /// No description provided for @msg_trusted_success.
  ///
  /// In en, this message translates to:
  /// **'Trusted access granted to {deviceName}'**
  String msg_trusted_success(String deviceName);

  /// No description provided for @msg_error_title.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get msg_error_title;

  /// No description provided for @msg_trust_error.
  ///
  /// In en, this message translates to:
  /// **'Cannot grant access'**
  String get msg_trust_error;

  /// No description provided for @unknown_device.
  ///
  /// In en, this message translates to:
  /// **'Unknown Device'**
  String get unknown_device;

  /// No description provided for @unknown_location.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown_location;

  /// No description provided for @birthday.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get birthday;

  /// No description provided for @contact_info.
  ///
  /// In en, this message translates to:
  /// **'Contact Info'**
  String get contact_info;

  /// No description provided for @btn_change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get btn_change;

  /// No description provided for @reauth_sms_title.
  ///
  /// In en, this message translates to:
  /// **'Re-authenticate via SMS'**
  String get reauth_sms_title;

  /// No description provided for @reauth_sending_otp.
  ///
  /// In en, this message translates to:
  /// **'Sending OTP to your phone number...'**
  String get reauth_sending_otp;

  /// No description provided for @reauth_enter_otp_msg.
  ///
  /// In en, this message translates to:
  /// **'Please enter the OTP just sent to {phone}.'**
  String reauth_enter_otp_msg(String phone);

  /// No description provided for @reauth_title.
  ///
  /// In en, this message translates to:
  /// **'Re-authenticate'**
  String get reauth_title;

  /// No description provided for @reauth_reason_msg.
  ///
  /// In en, this message translates to:
  /// **'Please enter your password to {reason}.'**
  String reauth_reason_msg(String reason);

  /// No description provided for @err_reauth_google_failed.
  ///
  /// In en, this message translates to:
  /// **'Google re-authentication failed'**
  String get err_reauth_google_failed;

  /// No description provided for @err_send_otp_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to send OTP: {error}'**
  String err_send_otp_failed(String error);

  /// No description provided for @err_invalid_otp_code.
  ///
  /// In en, this message translates to:
  /// **'Invalid OTP code'**
  String get err_invalid_otp_code;

  /// No description provided for @err_empty_password.
  ///
  /// In en, this message translates to:
  /// **'Please enter your password'**
  String get err_empty_password;

  /// No description provided for @err_wrong_password.
  ///
  /// In en, this message translates to:
  /// **'Incorrect password'**
  String get err_wrong_password;

  /// No description provided for @final_warning.
  ///
  /// In en, this message translates to:
  /// **'Final Warning'**
  String get final_warning;

  /// No description provided for @delete_account_warning.
  ///
  /// In en, this message translates to:
  /// **'Your smart home data will be permanently deleted. Type the username below to confirm.'**
  String get delete_account_warning;

  /// No description provided for @btn_still_delete.
  ///
  /// In en, this message translates to:
  /// **'Delete anyway'**
  String get btn_still_delete;

  /// No description provided for @err_trusted_device_only_delete.
  ///
  /// In en, this message translates to:
  /// **'You can only delete your account from a Trusted Device'**
  String get err_trusted_device_only_delete;

  /// No description provided for @register_review_info.
  ///
  /// In en, this message translates to:
  /// **'Review your details before creating the account.'**
  String get register_review_info;

  /// No description provided for @full_name_label.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get full_name_label;

  /// No description provided for @username_label_full.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username_label_full;

  /// No description provided for @phone_label.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phone_label;

  /// No description provided for @google_linked.
  ///
  /// In en, this message translates to:
  /// **'Google Linked: Verified'**
  String get google_linked;

  /// No description provided for @btn_edit_info.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get btn_edit_info;

  /// No description provided for @logout_device_title.
  ///
  /// In en, this message translates to:
  /// **'Log out device'**
  String get logout_device_title;

  /// No description provided for @btn_kick_device.
  ///
  /// In en, this message translates to:
  /// **'Sign out device'**
  String get btn_kick_device;

  /// No description provided for @this_device.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get this_device;

  /// No description provided for @last_access.
  ///
  /// In en, this message translates to:
  /// **'Last access'**
  String get last_access;

  /// No description provided for @msg_kick_success.
  ///
  /// In en, this message translates to:
  /// **'Device kicked out successfully!'**
  String get msg_kick_success;

  /// No description provided for @err_kick_failed.
  ///
  /// In en, this message translates to:
  /// **'Error kicking out device: {error}'**
  String err_kick_failed(String error);

  /// No description provided for @msg_trust_req_sent.
  ///
  /// In en, this message translates to:
  /// **'Trust request sent successfully!'**
  String get msg_trust_req_sent;

  /// No description provided for @err_trust_req_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to send trust request'**
  String get err_trust_req_failed;

  /// No description provided for @btn_confirm_update.
  ///
  /// In en, this message translates to:
  /// **'Confirm & Update'**
  String get btn_confirm_update;

  /// No description provided for @msg_kicked_desc.
  ///
  /// In en, this message translates to:
  /// **'Your access to this home has been revoked. The system will automatically switch to your default workspace.'**
  String get msg_kicked_desc;

  /// No description provided for @msg_disabled_desc.
  ///
  /// In en, this message translates to:
  /// **'Your account has been temporarily disabled'**
  String get msg_disabled_desc;

  /// No description provided for @msg_disabled_member.
  ///
  /// In en, this message translates to:
  /// **'Disabled {username}'**
  String msg_disabled_member(String username);

  /// No description provided for @msg_enabled_member.
  ///
  /// In en, this message translates to:
  /// **'Restored {username}'**
  String msg_enabled_member(String username);

  /// No description provided for @msg_role_granted.
  ///
  /// In en, this message translates to:
  /// **'Granted {role} to {username}'**
  String msg_role_granted(String role, String username);

  /// No description provided for @co_owner.
  ///
  /// In en, this message translates to:
  /// **'Co-owner'**
  String get co_owner;

  /// No description provided for @member_role.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get member_role;

  /// No description provided for @username_member.
  ///
  /// In en, this message translates to:
  /// **'Username or email'**
  String get username_member;

  /// No description provided for @err_no_permission_scene.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to edit/delete this shared scene because you are not the creator.'**
  String get err_no_permission_scene;

  /// No description provided for @schedule_view_only.
  ///
  /// In en, this message translates to:
  /// **'Schedule Details (View Only)'**
  String get schedule_view_only;

  /// No description provided for @device_label.
  ///
  /// In en, this message translates to:
  /// **'Device:'**
  String get device_label;

  /// No description provided for @time_on_label.
  ///
  /// In en, this message translates to:
  /// **'Turn On Time:'**
  String get time_on_label;

  /// No description provided for @time_off_label.
  ///
  /// In en, this message translates to:
  /// **'Turn Off Time:'**
  String get time_off_label;

  /// No description provided for @err_no_permission_schedule.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to edit this shared schedule. Only the owner or an authorized person can edit.'**
  String get err_no_permission_schedule;

  /// No description provided for @btn_close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get btn_close;

  /// No description provided for @update_phone_title.
  ///
  /// In en, this message translates to:
  /// **'Change phone number'**
  String get update_phone_title;

  /// No description provided for @update_email_title.
  ///
  /// In en, this message translates to:
  /// **'Change email address'**
  String get update_email_title;

  /// No description provided for @err_empty_phone.
  ///
  /// In en, this message translates to:
  /// **'Please enter a phone number'**
  String get err_empty_phone;

  /// No description provided for @err_empty_email.
  ///
  /// In en, this message translates to:
  /// **'Please enter an email'**
  String get err_empty_email;

  /// No description provided for @reason_update_contact.
  ///
  /// In en, this message translates to:
  /// **'confirm changing contact information'**
  String get reason_update_contact;

  /// No description provided for @err_phone_already_linked.
  ///
  /// In en, this message translates to:
  /// **'This phone number is already linked to another account'**
  String get err_phone_already_linked;

  /// No description provided for @err_check_data_failed.
  ///
  /// In en, this message translates to:
  /// **'Unable to check data, please try again'**
  String get err_check_data_failed;

  /// No description provided for @msg_verify_email_sent.
  ///
  /// In en, this message translates to:
  /// **'Verification email sent. Please check your inbox.'**
  String get msg_verify_email_sent;

  /// No description provided for @err_email_already_linked.
  ///
  /// In en, this message translates to:
  /// **'This email is already linked to another account'**
  String get err_email_already_linked;

  /// No description provided for @err_update_email.
  ///
  /// In en, this message translates to:
  /// **'Error updating email'**
  String get err_update_email;

  /// No description provided for @msg_update_phone_success.
  ///
  /// In en, this message translates to:
  /// **'Phone number updated successfully'**
  String get msg_update_phone_success;

  /// No description provided for @new_phone_number.
  ///
  /// In en, this message translates to:
  /// **'New Phone Number'**
  String get new_phone_number;

  /// No description provided for @new_email.
  ///
  /// In en, this message translates to:
  /// **'New Email'**
  String get new_email;

  /// No description provided for @enter_new_phone_desc.
  ///
  /// In en, this message translates to:
  /// **'Enter your new phone number to receive a code by text message.'**
  String get enter_new_phone_desc;

  /// No description provided for @enter_new_email_desc.
  ///
  /// In en, this message translates to:
  /// **'Enter your new email address to receive a verification link.'**
  String get enter_new_email_desc;

  /// No description provided for @email_address.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get email_address;

  /// No description provided for @send_verify_email.
  ///
  /// In en, this message translates to:
  /// **'Send verification email'**
  String get send_verify_email;

  /// No description provided for @err_require_trusted_device.
  ///
  /// In en, this message translates to:
  /// **'Only trusted devices can change linked accounts'**
  String get err_require_trusted_device;

  /// No description provided for @err_cannot_unlink_last.
  ///
  /// In en, this message translates to:
  /// **'Cannot unlink the only method (at least 1 Phone or Google link is required).'**
  String get err_cannot_unlink_last;

  /// No description provided for @msg_google_unlinked.
  ///
  /// In en, this message translates to:
  /// **'Google account unlinked successfully'**
  String get msg_google_unlinked;

  /// No description provided for @msg_google_linked.
  ///
  /// In en, this message translates to:
  /// **'Google account linked successfully'**
  String get msg_google_linked;

  /// No description provided for @msg_phone_unlinked.
  ///
  /// In en, this message translates to:
  /// **'Phone number unlinked successfully'**
  String get msg_phone_unlinked;

  /// No description provided for @status_linked.
  ///
  /// In en, this message translates to:
  /// **'Linked'**
  String get status_linked;

  /// No description provided for @status_unlinked.
  ///
  /// In en, this message translates to:
  /// **'Unlinked'**
  String get status_unlinked;

  /// No description provided for @status_linked_safe.
  ///
  /// In en, this message translates to:
  /// **'Safely linked'**
  String get status_linked_safe;

  /// No description provided for @err_unlinked_account.
  ///
  /// In en, this message translates to:
  /// **'Account is not linked to any Phone/Email!'**
  String get err_unlinked_account;

  /// No description provided for @err_too_many_requests.
  ///
  /// In en, this message translates to:
  /// **'Account is temporarily locked due to too many failed attempts. Please try again later.'**
  String get err_too_many_requests;

  /// No description provided for @err_missing_google_id.
  ///
  /// In en, this message translates to:
  /// **'Missing GOOGLE_CLIENT_ID configuration'**
  String get err_missing_google_id;

  /// No description provided for @confirm_kick_device.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to kick device {device}?'**
  String confirm_kick_device(Object device);

  /// No description provided for @reason_kick_device.
  ///
  /// In en, this message translates to:
  /// **'confirm kicking device'**
  String get reason_kick_device;

  /// No description provided for @status_logged_in.
  ///
  /// In en, this message translates to:
  /// **'Logged in'**
  String get status_logged_in;

  /// No description provided for @status_logged_out.
  ///
  /// In en, this message translates to:
  /// **'Logged out'**
  String get status_logged_out;

  /// No description provided for @btn_request_trust.
  ///
  /// In en, this message translates to:
  /// **'Request Trust'**
  String get btn_request_trust;

  /// No description provided for @btn_request_sent.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get btn_request_sent;

  /// No description provided for @err_send_email.
  ///
  /// In en, this message translates to:
  /// **'Error sending email'**
  String get err_send_email;

  /// No description provided for @toast_mqtt_timeout.
  ///
  /// In en, this message translates to:
  /// **'Device unresponsive, action reverted!'**
  String get toast_mqtt_timeout;

  /// No description provided for @owner_role.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get owner_role;

  /// No description provided for @status_disabled.
  ///
  /// In en, this message translates to:
  /// **'Temporarily disabled'**
  String get status_disabled;

  /// No description provided for @status_normal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get status_normal;

  /// No description provided for @err_no_phone_linked.
  ///
  /// In en, this message translates to:
  /// **'This account is not linked to a phone number for recovery.'**
  String get err_no_phone_linked;

  /// No description provided for @btn_create_account.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get btn_create_account;

  /// No description provided for @enter.
  ///
  /// In en, this message translates to:
  /// **'Enter'**
  String get enter;

  /// No description provided for @last_login.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get last_login;

  /// No description provided for @notification.
  ///
  /// In en, this message translates to:
  /// **'Notification'**
  String get notification;

  /// No description provided for @session_expired.
  ///
  /// In en, this message translates to:
  /// **'Session expired.'**
  String get session_expired;

  /// No description provided for @by_admin.
  ///
  /// In en, this message translates to:
  /// **'by home admin'**
  String get by_admin;

  /// No description provided for @err_switch_home_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to switch home:'**
  String get err_switch_home_failed;

  /// No description provided for @a_member.
  ///
  /// In en, this message translates to:
  /// **'A member'**
  String get a_member;

  /// No description provided for @act_add_timer.
  ///
  /// In en, this message translates to:
  /// **'added a new timer'**
  String get act_add_timer;

  /// No description provided for @act_cancel_timer.
  ///
  /// In en, this message translates to:
  /// **'canceled a timer'**
  String get act_cancel_timer;

  /// No description provided for @act_edit_scene.
  ///
  /// In en, this message translates to:
  /// **'edited a scene'**
  String get act_edit_scene;

  /// No description provided for @act_add_scene.
  ///
  /// In en, this message translates to:
  /// **'added a new scene'**
  String get act_add_scene;

  /// No description provided for @confirm_delete_scene.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this scene?'**
  String get confirm_delete_scene;

  /// No description provided for @act_delete_scene.
  ///
  /// In en, this message translates to:
  /// **'deleted a scene'**
  String get act_delete_scene;

  /// No description provided for @msg_scene_deleted.
  ///
  /// In en, this message translates to:
  /// **'Scene deleted successfully!'**
  String get msg_scene_deleted;

  /// No description provided for @err_select_device.
  ///
  /// In en, this message translates to:
  /// **'Please select a device'**
  String get err_select_device;

  /// No description provided for @act_edit_schedule.
  ///
  /// In en, this message translates to:
  /// **'edited a schedule'**
  String get act_edit_schedule;

  /// No description provided for @act_add_schedule.
  ///
  /// In en, this message translates to:
  /// **'added a new schedule'**
  String get act_add_schedule;

  /// No description provided for @act_delete_schedule.
  ///
  /// In en, this message translates to:
  /// **'deleted a schedule'**
  String get act_delete_schedule;

  /// No description provided for @err_esp32_already_linked.
  ///
  /// In en, this message translates to:
  /// **'The ESP32 device is already linked to this home. You cannot set it up again.'**
  String get err_esp32_already_linked;

  /// No description provided for @someone.
  ///
  /// In en, this message translates to:
  /// **'Someone'**
  String get someone;

  /// No description provided for @msg_grant_edit.
  ///
  /// In en, this message translates to:
  /// **'Granted automation edit permission to'**
  String get msg_grant_edit;

  /// No description provided for @msg_revoke_edit.
  ///
  /// In en, this message translates to:
  /// **'Revoked automation edit permission from'**
  String get msg_revoke_edit;

  /// No description provided for @tooltip_permission.
  ///
  /// In en, this message translates to:
  /// **'Set Permission'**
  String get tooltip_permission;

  /// No description provided for @btn_kick.
  ///
  /// In en, this message translates to:
  /// **'Remove member'**
  String get btn_kick;

  /// No description provided for @err_empty_admin_pass.
  ///
  /// In en, this message translates to:
  /// **'Enter the admin password.'**
  String get err_empty_admin_pass;

  /// No description provided for @step_check_esp_connection.
  ///
  /// In en, this message translates to:
  /// **'Checking connection to ESP32...'**
  String get step_check_esp_connection;

  /// No description provided for @step_esp_unreachable.
  ///
  /// In en, this message translates to:
  /// **'Cannot connect to ESP32. Please connect to \'ZenHome_Setup_...\' WiFi.'**
  String get step_esp_unreachable;

  /// No description provided for @step_sending_config.
  ///
  /// In en, this message translates to:
  /// **'Sending configuration to device...'**
  String get step_sending_config;

  /// No description provided for @step_config_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to send config. Please try again.'**
  String get step_config_failed;

  /// No description provided for @step_waiting_reboot.
  ///
  /// In en, this message translates to:
  /// **'Waiting for device to reboot and connect (might take 1-2 minutes)...'**
  String get step_waiting_reboot;

  /// No description provided for @step_setup_failed.
  ///
  /// In en, this message translates to:
  /// **'Wrong WiFi password or MQTT failed. Please hold BOOT button for 5s to reset and try again.'**
  String get step_setup_failed;

  /// No description provided for @err_device_id_exists.
  ///
  /// In en, this message translates to:
  /// **'Device ID already exists!'**
  String get err_device_id_exists;

  /// No description provided for @esp32_hub.
  ///
  /// In en, this message translates to:
  /// **'Central Hub (ESP32)'**
  String get esp32_hub;

  /// No description provided for @reason_delete_account.
  ///
  /// In en, this message translates to:
  /// **'continue the account deletion process'**
  String get reason_delete_account;

  /// No description provided for @err_delete_account.
  ///
  /// In en, this message translates to:
  /// **'Error deleting account'**
  String get err_delete_account;

  /// No description provided for @msg_confirm_leave_home.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to leave this home? You will lose all control.'**
  String get msg_confirm_leave_home;

  /// No description provided for @btn_leave_home.
  ///
  /// In en, this message translates to:
  /// **'Leave this home'**
  String get btn_leave_home;

  /// No description provided for @leave_home_title.
  ///
  /// In en, this message translates to:
  /// **'ACCESS MANAGEMENT'**
  String get leave_home_title;

  /// No description provided for @msg_leave_home_success.
  ///
  /// In en, this message translates to:
  /// **'Successfully left the virtual home.'**
  String get msg_leave_home_success;

  /// No description provided for @google_register_hint.
  ///
  /// In en, this message translates to:
  /// **'Google verified your account. Set a password to complete registration.'**
  String get google_register_hint;

  /// No description provided for @unlinked.
  ///
  /// In en, this message translates to:
  /// **'Not linked'**
  String get unlinked;

  /// No description provided for @verify_identity.
  ///
  /// In en, this message translates to:
  /// **'verify identity'**
  String get verify_identity;

  /// No description provided for @reauth_google_msg.
  ///
  /// In en, this message translates to:
  /// **'You need to sign in again with your Google account to continue.'**
  String get reauth_google_msg;

  /// No description provided for @err_hub_offline_delete.
  ///
  /// In en, this message translates to:
  /// **'The central hub is offline. Please turn on the Hub to clean up device memory before deleting your account.'**
  String get err_hub_offline_delete;

  /// No description provided for @warning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get warning;

  /// No description provided for @err_email_not_registered.
  ///
  /// In en, this message translates to:
  /// **'This email is not registered!'**
  String get err_email_not_registered;

  /// No description provided for @err_credential_in_use.
  ///
  /// In en, this message translates to:
  /// **'This credential is already in use by another account.'**
  String get err_credential_in_use;

  /// No description provided for @shared_home.
  ///
  /// In en, this message translates to:
  /// **'Shared Home'**
  String get shared_home;

  /// No description provided for @send_sms.
  ///
  /// In en, this message translates to:
  /// **'Send OTP via SMS'**
  String get send_sms;

  /// No description provided for @err_no_recovery_method.
  ///
  /// In en, this message translates to:
  /// **'Your account has no recovery methods linked!'**
  String get err_no_recovery_method;

  /// No description provided for @choose_reset_method.
  ///
  /// In en, this message translates to:
  /// **'Please choose a recovery method:'**
  String get choose_reset_method;

  /// No description provided for @verify_via_google.
  ///
  /// In en, this message translates to:
  /// **'Verify via Google'**
  String get verify_via_google;

  /// No description provided for @account_found.
  ///
  /// In en, this message translates to:
  /// **'Account Found'**
  String get account_found;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm_unlink_google.
  ///
  /// In en, this message translates to:
  /// **'Unlink Google Account'**
  String get confirm_unlink_google;

  /// No description provided for @confirm_unlink_google_desc.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to unlink this Google account? (You can link it again later)'**
  String get confirm_unlink_google_desc;

  /// No description provided for @confirm_unlink_phone.
  ///
  /// In en, this message translates to:
  /// **'Unlink Phone Number'**
  String get confirm_unlink_phone;

  /// No description provided for @confirm_unlink_phone_desc.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to unlink this phone number? You will no longer be able to log in with it.'**
  String get confirm_unlink_phone_desc;

  /// No description provided for @confirm_change_phone.
  ///
  /// In en, this message translates to:
  /// **'Change Phone Number'**
  String get confirm_change_phone;

  /// No description provided for @confirm_change_phone_desc.
  ///
  /// In en, this message translates to:
  /// **'Changing your phone number will also change your login username. Are you sure you want to continue?'**
  String get confirm_change_phone_desc;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @confirm_exit.
  ///
  /// In en, this message translates to:
  /// **'Confirm Exit'**
  String get confirm_exit;

  /// No description provided for @msg_unsaved_changes.
  ///
  /// In en, this message translates to:
  /// **'Save your changes before leaving the profile?'**
  String get msg_unsaved_changes;

  /// No description provided for @app_version_title.
  ///
  /// In en, this message translates to:
  /// **'VERSION & UPDATES'**
  String get app_version_title;

  /// No description provided for @check_for_updates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get check_for_updates;

  /// No description provided for @btn_check.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get btn_check;

  /// No description provided for @checking_update.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates...'**
  String get checking_update;

  /// No description provided for @update_dialog_critical_badge.
  ///
  /// In en, this message translates to:
  /// **'Update required'**
  String get update_dialog_critical_badge;

  /// No description provided for @update_dialog_new_badge.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get update_dialog_new_badge;

  /// No description provided for @current_version.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get current_version;

  /// No description provided for @latest_version.
  ///
  /// In en, this message translates to:
  /// **'Latest'**
  String get latest_version;

  /// No description provided for @whats_new_in_release.
  ///
  /// In en, this message translates to:
  /// **'What’s new'**
  String get whats_new_in_release;

  /// No description provided for @btn_later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get btn_later;

  /// No description provided for @btn_update_now.
  ///
  /// In en, this message translates to:
  /// **'Update Now'**
  String get btn_update_now;

  /// No description provided for @err_cannot_check_update.
  ///
  /// In en, this message translates to:
  /// **'Unable to check for updates at this time. Please try again later.'**
  String get err_cannot_check_update;

  /// No description provided for @msg_app_up_to_date.
  ///
  /// In en, this message translates to:
  /// **'You are using the latest version!'**
  String get msg_app_up_to_date;

  /// No description provided for @downloading_update.
  ///
  /// In en, this message translates to:
  /// **'Downloading update...'**
  String get downloading_update;

  /// No description provided for @preparing_download.
  ///
  /// In en, this message translates to:
  /// **'Preparing download...'**
  String get preparing_download;

  /// No description provided for @opening_installer.
  ///
  /// In en, this message translates to:
  /// **'Launching installer...'**
  String get opening_installer;

  /// No description provided for @download_error.
  ///
  /// In en, this message translates to:
  /// **'Could not download update from server'**
  String get download_error;

  /// No description provided for @new_version_available_title.
  ///
  /// In en, this message translates to:
  /// **'🚀 New ZenHome update available!'**
  String get new_version_available_title;

  /// No description provided for @new_version_available_body.
  ///
  /// In en, this message translates to:
  /// **'A new version is ready. Tap to update now!'**
  String get new_version_available_body;

  /// No description provided for @has_new_version_badge.
  ///
  /// In en, this message translates to:
  /// **'NEW UPDATE'**
  String get has_new_version_badge;

  /// No description provided for @btn_download_in_background.
  ///
  /// In en, this message translates to:
  /// **'Download in background'**
  String get btn_download_in_background;

  /// No description provided for @downloading_in_background_title.
  ///
  /// In en, this message translates to:
  /// **'Downloading ZenHome update'**
  String get downloading_in_background_title;

  /// No description provided for @download_complete_title.
  ///
  /// In en, this message translates to:
  /// **'Update download completed'**
  String get download_complete_title;

  /// No description provided for @download_complete_body.
  ///
  /// In en, this message translates to:
  /// **'Opening installer...'**
  String get download_complete_body;

  /// No description provided for @tab_scenes.
  ///
  /// In en, this message translates to:
  /// **'Scenes'**
  String get tab_scenes;

  /// No description provided for @tab_automation.
  ///
  /// In en, this message translates to:
  /// **'Automations'**
  String get tab_automation;

  /// No description provided for @automation_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Device Timers & Automated Schedules'**
  String get automation_subtitle;

  /// No description provided for @device_not_linked_title.
  ///
  /// In en, this message translates to:
  /// **'Device Not Linked'**
  String get device_not_linked_title;

  /// No description provided for @device_not_linked_desc.
  ///
  /// In en, this message translates to:
  /// **'Utilities require pairing with a ZenHome Hub controller to run scenes and automations.'**
  String get device_not_linked_desc;

  /// No description provided for @device_offline_title.
  ///
  /// In en, this message translates to:
  /// **'System is Offline'**
  String get device_offline_title;

  /// No description provided for @device_offline_desc.
  ///
  /// In en, this message translates to:
  /// **'ZenHome Hub controller is unreachable. Waiting to reconnect to device...'**
  String get device_offline_desc;

  /// No description provided for @btn_setup_hub.
  ///
  /// In en, this message translates to:
  /// **'Set up Wi-Fi Hub'**
  String get btn_setup_hub;

  /// No description provided for @btn_reconnect.
  ///
  /// In en, this message translates to:
  /// **'Retry Connection'**
  String get btn_reconnect;

  /// No description provided for @not_set.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get not_set;

  /// No description provided for @full_name.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get full_name;

  /// No description provided for @linked.
  ///
  /// In en, this message translates to:
  /// **'Linked'**
  String get linked;

  /// No description provided for @unlink.
  ///
  /// In en, this message translates to:
  /// **'Unlink'**
  String get unlink;

  /// No description provided for @link.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get link;

  /// No description provided for @security_and_devices.
  ///
  /// In en, this message translates to:
  /// **'Security and devices'**
  String get security_and_devices;

  /// No description provided for @danger_zone.
  ///
  /// In en, this message translates to:
  /// **'Danger Zone'**
  String get danger_zone;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @already_have_account.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get already_have_account;

  /// No description provided for @access_restricted.
  ///
  /// In en, this message translates to:
  /// **'Access restricted'**
  String get access_restricted;

  /// No description provided for @manage_members.
  ///
  /// In en, this message translates to:
  /// **'Manage members'**
  String get manage_members;

  /// No description provided for @online.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get online;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offline;

  /// No description provided for @btn_add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get btn_add;

  /// No description provided for @err_only_gmail_supported.
  ///
  /// In en, this message translates to:
  /// **'Enter an email ending in @gmail.com.'**
  String get err_only_gmail_supported;

  /// No description provided for @reauth_google_select_account.
  ///
  /// In en, this message translates to:
  /// **'Please select the correct linked Google account ({email}) to verify!'**
  String reauth_google_select_account(String email);

  /// No description provided for @email_google.
  ///
  /// In en, this message translates to:
  /// **'Email (Google)'**
  String get email_google;

  /// No description provided for @update_phone_tooltip.
  ///
  /// In en, this message translates to:
  /// **'Update Phone (OTP)'**
  String get update_phone_tooltip;

  /// No description provided for @report_bug_title.
  ///
  /// In en, this message translates to:
  /// **'Report Issue & Feedback'**
  String get report_bug_title;

  /// No description provided for @report_bug_desc.
  ///
  /// In en, this message translates to:
  /// **'Send feedback directly to the development team'**
  String get report_bug_desc;

  /// No description provided for @err_esp_required_for_invite.
  ///
  /// In en, this message translates to:
  /// **'You must link an ESP32 central hub to this home before inviting members.'**
  String get err_esp_required_for_invite;

  /// No description provided for @esp_required_for_invite_title.
  ///
  /// In en, this message translates to:
  /// **'ESP32 Hub Required'**
  String get esp_required_for_invite_title;

  /// No description provided for @esp_required_for_invite_desc.
  ///
  /// In en, this message translates to:
  /// **'Home sharing requires your home to be paired with a ZenHome Central Hub.'**
  String get esp_required_for_invite_desc;

  /// No description provided for @btn_link_hub_now.
  ///
  /// In en, this message translates to:
  /// **'Set up Wi-Fi Hub Now'**
  String get btn_link_hub_now;

  /// No description provided for @invite_member_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Invite family members to monitor and control smart home devices together'**
  String get invite_member_subtitle;

  /// No description provided for @role_co_owner_desc.
  ///
  /// In en, this message translates to:
  /// **'Control shared devices and edit their automations'**
  String get role_co_owner_desc;

  /// No description provided for @role_member_desc.
  ///
  /// In en, this message translates to:
  /// **'Device control & status viewing'**
  String get role_member_desc;

  /// No description provided for @member_active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get member_active;

  /// No description provided for @member_disabled.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get member_disabled;

  /// No description provided for @automation_edit_allowed.
  ///
  /// In en, this message translates to:
  /// **'Can edit automations'**
  String get automation_edit_allowed;

  /// No description provided for @automation_edit_denied.
  ///
  /// In en, this message translates to:
  /// **'View-only automations'**
  String get automation_edit_denied;

  /// No description provided for @admin_mapping_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Assign a room and a control pin to each device.'**
  String get admin_mapping_subtitle;

  /// No description provided for @sort_devices.
  ///
  /// In en, this message translates to:
  /// **'Sort Devices'**
  String get sort_devices;

  /// No description provided for @sorted_devices_success.
  ///
  /// In en, this message translates to:
  /// **'Devices sorted successfully'**
  String get sorted_devices_success;

  /// No description provided for @err_link_esp_first.
  ///
  /// In en, this message translates to:
  /// **'Please link an ESP32 hub before adding new devices!'**
  String get err_link_esp_first;

  /// No description provided for @device_empty_list.
  ///
  /// In en, this message translates to:
  /// **'No devices found'**
  String get device_empty_list;

  /// No description provided for @device_empty_desc.
  ///
  /// In en, this message translates to:
  /// **'Add your first device to assign a room and a control pin.'**
  String get device_empty_desc;

  /// No description provided for @btn_update_device.
  ///
  /// In en, this message translates to:
  /// **'Update Device'**
  String get btn_update_device;

  /// No description provided for @edit_device_title.
  ///
  /// In en, this message translates to:
  /// **'Edit Device'**
  String get edit_device_title;

  /// No description provided for @add_device_title.
  ///
  /// In en, this message translates to:
  /// **'Add device'**
  String get add_device_title;

  /// No description provided for @device_name_label.
  ///
  /// In en, this message translates to:
  /// **'Device name'**
  String get device_name_label;

  /// No description provided for @device_id_label.
  ///
  /// In en, this message translates to:
  /// **'Device ID'**
  String get device_id_label;

  /// No description provided for @select_pin_label.
  ///
  /// In en, this message translates to:
  /// **'Relay pin'**
  String get select_pin_label;

  /// No description provided for @unsaved_changes_device_title.
  ///
  /// In en, this message translates to:
  /// **'Discard unsaved changes?'**
  String get unsaved_changes_device_title;

  /// No description provided for @unsaved_changes_device_desc.
  ///
  /// In en, this message translates to:
  /// **'Leaving now discards all unsaved changes to rooms, devices and pins.'**
  String get unsaved_changes_device_desc;

  /// No description provided for @confirm_delete_device_title.
  ///
  /// In en, this message translates to:
  /// **'Delete Device'**
  String get confirm_delete_device_title;

  /// No description provided for @confirm_delete_device_desc.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to remove this device from this home?'**
  String get confirm_delete_device_desc;

  /// No description provided for @mark_all_read.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get mark_all_read;

  /// No description provided for @notification_category_all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get notification_category_all;

  /// No description provided for @notification_category_update.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get notification_category_update;

  /// No description provided for @notification_category_important.
  ///
  /// In en, this message translates to:
  /// **'Important'**
  String get notification_category_important;

  /// No description provided for @notification_category_schedule.
  ///
  /// In en, this message translates to:
  /// **'Schedules'**
  String get notification_category_schedule;

  /// No description provided for @notification_category_timer.
  ///
  /// In en, this message translates to:
  /// **'Timers'**
  String get notification_category_timer;

  /// No description provided for @notification_category_action.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get notification_category_action;

  /// No description provided for @notification_category_other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get notification_category_other;

  /// No description provided for @empty_notification_desc.
  ///
  /// In en, this message translates to:
  /// **'Your notification inbox is clean. New events will appear here.'**
  String get empty_notification_desc;

  /// No description provided for @shared_home_badge.
  ///
  /// In en, this message translates to:
  /// **'Shared Home'**
  String get shared_home_badge;

  /// No description provided for @no_internet_title.
  ///
  /// In en, this message translates to:
  /// **'No Internet Connection'**
  String get no_internet_title;

  /// No description provided for @no_internet_desc.
  ///
  /// In en, this message translates to:
  /// **'Please check your Wi-Fi or cellular (4G/5G) network to continue using ZenHome.'**
  String get no_internet_desc;

  /// No description provided for @no_internet_banner.
  ///
  /// In en, this message translates to:
  /// **'No Internet connection. Operating in Offline Mode.'**
  String get no_internet_banner;

  /// No description provided for @internet_restored_banner.
  ///
  /// In en, this message translates to:
  /// **'Internet connection restored.'**
  String get internet_restored_banner;

  /// No description provided for @btn_continue_offline.
  ///
  /// In en, this message translates to:
  /// **'Continue Offline'**
  String get btn_continue_offline;

  /// No description provided for @wifi_prep_title.
  ///
  /// In en, this message translates to:
  /// **'Device Preparation'**
  String get wifi_prep_title;

  /// No description provided for @wifi_prep_desc.
  ///
  /// In en, this message translates to:
  /// **'Prepare the ZenHome Hub (ESP32) controller before installation.'**
  String get wifi_prep_desc;

  /// No description provided for @wifi_step1_title.
  ///
  /// In en, this message translates to:
  /// **'Power on the Hub'**
  String get wifi_step1_title;

  /// No description provided for @wifi_step1_desc.
  ///
  /// In en, this message translates to:
  /// **'Use the USB-C port and the power supply specified for your Hub.'**
  String get wifi_step1_desc;

  /// No description provided for @wifi_step2_title.
  ///
  /// In en, this message translates to:
  /// **'Check the indicator'**
  String get wifi_step2_title;

  /// No description provided for @wifi_step2_desc.
  ///
  /// In en, this message translates to:
  /// **'The Hub is ready for setup when the blue light blinks.'**
  String get wifi_step2_desc;

  /// No description provided for @wifi_step3_title.
  ///
  /// In en, this message translates to:
  /// **'Connect phone to device Wi-Fi'**
  String get wifi_step3_title;

  /// No description provided for @wifi_step3_desc.
  ///
  /// In en, this message translates to:
  /// **'Open Wi-Fi Settings on your phone and select the network starting with \'ZenHome_Setup_...\' (No password required).'**
  String get wifi_step3_desc;

  /// No description provided for @wifi_step_prep.
  ///
  /// In en, this message translates to:
  /// **'Preparation'**
  String get wifi_step_prep;

  /// No description provided for @wifi_step_config.
  ///
  /// In en, this message translates to:
  /// **'Config'**
  String get wifi_step_config;

  /// No description provided for @wifi_step_pair.
  ///
  /// In en, this message translates to:
  /// **'Pairing'**
  String get wifi_step_pair;

  /// No description provided for @wifi_step_done.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get wifi_step_done;

  /// No description provided for @wifi_checking_esp.
  ///
  /// In en, this message translates to:
  /// **'Scanning for device...'**
  String get wifi_checking_esp;

  /// No description provided for @wifi_check_esp_btn.
  ///
  /// In en, this message translates to:
  /// **'Check connection only'**
  String get wifi_check_esp_btn;

  /// No description provided for @wifi_found_esp.
  ///
  /// In en, this message translates to:
  /// **'Device found!'**
  String get wifi_found_esp;

  /// No description provided for @wifi_check_conn_label.
  ///
  /// In en, this message translates to:
  /// **'Check connection:'**
  String get wifi_check_conn_label;

  /// No description provided for @wifi_btn_continue_config.
  ///
  /// In en, this message translates to:
  /// **'Continue: Wi-Fi Setup'**
  String get wifi_btn_continue_config;

  /// No description provided for @wifi_home_info_section.
  ///
  /// In en, this message translates to:
  /// **'Home Wi-Fi · 2.4 GHz'**
  String get wifi_home_info_section;

  /// No description provided for @wifi_admin_pass_section.
  ///
  /// In en, this message translates to:
  /// **'Hub security'**
  String get wifi_admin_pass_section;

  /// No description provided for @wifi_admin_pass_label.
  ///
  /// In en, this message translates to:
  /// **'Technical Password'**
  String get wifi_admin_pass_label;

  /// No description provided for @wifi_admin_pass_hint.
  ///
  /// In en, this message translates to:
  /// **'Board admin password'**
  String get wifi_admin_pass_hint;

  /// No description provided for @wifi_confirm_admin_pass_label.
  ///
  /// In en, this message translates to:
  /// **'Confirm Technical Password'**
  String get wifi_confirm_admin_pass_label;

  /// No description provided for @wifi_confirm_admin_pass_hint.
  ///
  /// In en, this message translates to:
  /// **'Re-enter technical password'**
  String get wifi_confirm_admin_pass_hint;

  /// No description provided for @wifi_mqtt_adv_title.
  ///
  /// In en, this message translates to:
  /// **'Advanced MQTT settings'**
  String get wifi_mqtt_adv_title;

  /// No description provided for @wifi_mqtt_default_cloud.
  ///
  /// In en, this message translates to:
  /// **'Default EMQX Cloud'**
  String get wifi_mqtt_default_cloud;

  /// No description provided for @wifi_btn_back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get wifi_btn_back;

  /// No description provided for @wifi_btn_start_pairing.
  ///
  /// In en, this message translates to:
  /// **'Start Pairing'**
  String get wifi_btn_start_pairing;

  /// No description provided for @wifi_pairing_failed_title.
  ///
  /// In en, this message translates to:
  /// **'Pairing Failed'**
  String get wifi_pairing_failed_title;

  /// No description provided for @wifi_btn_change_wifi_pass.
  ///
  /// In en, this message translates to:
  /// **'Edit Wi-Fi details'**
  String get wifi_btn_change_wifi_pass;

  /// No description provided for @wifi_btn_retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get wifi_btn_retry;

  /// No description provided for @wifi_pairing_success_title.
  ///
  /// In en, this message translates to:
  /// **'Hub paired'**
  String get wifi_pairing_success_title;

  /// No description provided for @wifi_pairing_success_desc.
  ///
  /// In en, this message translates to:
  /// **'The Hub is connected. Next, choose a device for each relay.'**
  String get wifi_pairing_success_desc;

  /// No description provided for @wifi_btn_device_mapping.
  ///
  /// In en, this message translates to:
  /// **'Set up relays'**
  String get wifi_btn_device_mapping;

  /// No description provided for @wifi_btn_return_home.
  ///
  /// In en, this message translates to:
  /// **'Return to Home'**
  String get wifi_btn_return_home;

  /// No description provided for @wifi_esp_connected.
  ///
  /// In en, this message translates to:
  /// **'Connected to ESP32 ({mac})'**
  String wifi_esp_connected(Object mac);

  /// No description provided for @wifi_esp_not_found.
  ///
  /// In en, this message translates to:
  /// **'Device not found. Make sure phone is connected to \'ZenHome_Setup_...\' Wi-Fi'**
  String get wifi_esp_not_found;

  /// No description provided for @wifi_waiting_mqtt.
  ///
  /// In en, this message translates to:
  /// **'Waiting for device to connect to Wi-Fi and become online on MQTT server...'**
  String get wifi_waiting_mqtt;

  /// No description provided for @wifi_pair_error_hint.
  ///
  /// In en, this message translates to:
  /// **'Wrong Wi-Fi password or device cannot connect to server. Please hold the BOOT button for 5s to reset and retry.'**
  String get wifi_pair_error_hint;

  /// No description provided for @bug_report_category_ui.
  ///
  /// In en, this message translates to:
  /// **'User Interface'**
  String get bug_report_category_ui;

  /// No description provided for @bug_report_category_network.
  ///
  /// In en, this message translates to:
  /// **'Network Connection'**
  String get bug_report_category_network;

  /// No description provided for @bug_report_category_control.
  ///
  /// In en, this message translates to:
  /// **'Device Control'**
  String get bug_report_category_control;

  /// No description provided for @bug_report_category_scene.
  ///
  /// In en, this message translates to:
  /// **'Scenes & Automation'**
  String get bug_report_category_scene;

  /// No description provided for @bug_report_category_other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get bug_report_category_other;

  /// No description provided for @bug_report_err_empty_title.
  ///
  /// In en, this message translates to:
  /// **'Enter a report title.'**
  String get bug_report_err_empty_title;

  /// No description provided for @bug_report_err_empty_desc.
  ///
  /// In en, this message translates to:
  /// **'Describe the problem you encountered.'**
  String get bug_report_err_empty_desc;

  /// No description provided for @bug_report_device_mobile.
  ///
  /// In en, this message translates to:
  /// **'Mobile'**
  String get bug_report_device_mobile;

  /// No description provided for @bug_report_user_zenhome.
  ///
  /// In en, this message translates to:
  /// **'ZenHome User'**
  String get bug_report_user_zenhome;

  /// No description provided for @bug_report_success_msg.
  ///
  /// In en, this message translates to:
  /// **'Bug report submitted successfully! The admin team will review your feedback.'**
  String get bug_report_success_msg;

  /// No description provided for @bug_report_send_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to submit report:'**
  String get bug_report_send_failed;

  /// No description provided for @bug_report_modal_title.
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get bug_report_modal_title;

  /// No description provided for @bug_report_modal_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Describe what happened so the support team can investigate.'**
  String get bug_report_modal_subtitle;

  /// No description provided for @bug_report_category_label.
  ///
  /// In en, this message translates to:
  /// **'Issue Category'**
  String get bug_report_category_label;

  /// No description provided for @bug_report_title_label.
  ///
  /// In en, this message translates to:
  /// **'Summary Title'**
  String get bug_report_title_label;

  /// No description provided for @bug_report_title_hint.
  ///
  /// In en, this message translates to:
  /// **'For example, the fan does not respond'**
  String get bug_report_title_hint;

  /// No description provided for @bug_report_desc_label.
  ///
  /// In en, this message translates to:
  /// **'Detailed Description'**
  String get bug_report_desc_label;

  /// No description provided for @bug_report_desc_hint.
  ///
  /// In en, this message translates to:
  /// **'What did you do and what happened next?'**
  String get bug_report_desc_hint;

  /// No description provided for @bug_report_auto_attach_hint.
  ///
  /// In en, this message translates to:
  /// **'Reports include your name, account ID, available contact details, device model and app version. Leave out passwords and verification codes.'**
  String get bug_report_auto_attach_hint;

  /// No description provided for @bug_report_btn_submit.
  ///
  /// In en, this message translates to:
  /// **'Submit Bug Report'**
  String get bug_report_btn_submit;

  /// No description provided for @tooltip_change_phone.
  ///
  /// In en, this message translates to:
  /// **'Change phone number'**
  String get tooltip_change_phone;

  /// No description provided for @err_create_pass_before_unlink_google.
  ///
  /// In en, this message translates to:
  /// **'You must create a password (in Change Password) before unlinking Google to be able to sign in.'**
  String get err_create_pass_before_unlink_google;

  /// No description provided for @err_create_pass_before_unlink_phone.
  ///
  /// In en, this message translates to:
  /// **'You must create a password (in Change Password) before unlinking phone to ensure you can still sign in.'**
  String get err_create_pass_before_unlink_phone;

  /// No description provided for @btn_leave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get btn_leave;

  /// No description provided for @btn_stay.
  ///
  /// In en, this message translates to:
  /// **'Stay'**
  String get btn_stay;

  /// No description provided for @register_sms_otp_hint.
  ///
  /// In en, this message translates to:
  /// **'A verification OTP will be sent via SMS to activate your account.'**
  String get register_sms_otp_hint;

  /// No description provided for @register_btn_get_otp.
  ///
  /// In en, this message translates to:
  /// **'Continue to receive OTP'**
  String get register_btn_get_otp;

  /// No description provided for @register_verified_phone.
  ///
  /// In en, this message translates to:
  /// **'Verified: {phone}'**
  String register_verified_phone(Object phone);

  /// No description provided for @err_reauth_select_google.
  ///
  /// In en, this message translates to:
  /// **'Please select the matching linked Google account ({email}) to authenticate!'**
  String err_reauth_select_google(Object email);

  /// No description provided for @err_google_auth_failed.
  ///
  /// In en, this message translates to:
  /// **'Google authentication error: {err}'**
  String err_google_auth_failed(Object err);

  /// No description provided for @role_co_owner_full.
  ///
  /// In en, this message translates to:
  /// **'Co-owner'**
  String get role_co_owner_full;

  /// No description provided for @device_count_label.
  ///
  /// In en, this message translates to:
  /// **'{count} devices'**
  String device_count_label(Object count);

  /// No description provided for @relay_device_title.
  ///
  /// In en, this message translates to:
  /// **'Relays and devices'**
  String get relay_device_title;

  /// No description provided for @switching_to_home.
  ///
  /// In en, this message translates to:
  /// **'Switching to {name}...'**
  String switching_to_home(Object name);

  /// No description provided for @switched_to_home.
  ///
  /// In en, this message translates to:
  /// **'Connected to {name}'**
  String switched_to_home(Object name);

  /// No description provided for @update_confirm_cancel_title.
  ///
  /// In en, this message translates to:
  /// **'Stop downloading the update?'**
  String get update_confirm_cancel_title;

  /// No description provided for @update_confirm_cancel_desc.
  ///
  /// In en, this message translates to:
  /// **'Canceling will stop this download.'**
  String get update_confirm_cancel_desc;

  /// No description provided for @update_keep_downloading.
  ///
  /// In en, this message translates to:
  /// **'Keep Downloading'**
  String get update_keep_downloading;

  /// No description provided for @update_btn_cancel_download.
  ///
  /// In en, this message translates to:
  /// **'Cancel Download'**
  String get update_btn_cancel_download;

  /// No description provided for @update_download_failed_title.
  ///
  /// In en, this message translates to:
  /// **'Update Download Failed'**
  String get update_download_failed_title;

  /// No description provided for @update_troubleshoot_title.
  ///
  /// In en, this message translates to:
  /// **'Troubleshooting Checklist'**
  String get update_troubleshoot_title;

  /// No description provided for @update_troubleshoot_step1.
  ///
  /// In en, this message translates to:
  /// **'• Ensure phone and ZenHome server computer are on the same Wi-Fi network.'**
  String get update_troubleshoot_step1;

  /// No description provided for @update_troubleshoot_step2.
  ///
  /// In en, this message translates to:
  /// **'Check the connection to {ip}.'**
  String update_troubleshoot_step2(Object ip);

  /// No description provided for @update_troubleshoot_step3.
  ///
  /// In en, this message translates to:
  /// **'• If direct in-app download fails, you can download the APK file directly via Browser.'**
  String get update_troubleshoot_step3;

  /// No description provided for @update_btn_browser.
  ///
  /// In en, this message translates to:
  /// **'Open in browser'**
  String get update_btn_browser;

  /// No description provided for @update_cannot_open_link.
  ///
  /// In en, this message translates to:
  /// **'Could not open update link: {url}'**
  String update_cannot_open_link(Object url);

  /// No description provided for @update_direct_failed.
  ///
  /// In en, this message translates to:
  /// **'Update download failed'**
  String get update_direct_failed;

  /// No description provided for @update_time_remaining_s.
  ///
  /// In en, this message translates to:
  /// **'~{sec}s remaining'**
  String update_time_remaining_s(Object sec);

  /// No description provided for @update_time_remaining_ms.
  ///
  /// In en, this message translates to:
  /// **'~{min}m {sec}s remaining'**
  String update_time_remaining_ms(Object min, Object sec);

  /// No description provided for @update_speed_connecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting...'**
  String get update_speed_connecting;

  /// No description provided for @wifi_scan_esp_btn.
  ///
  /// In en, this message translates to:
  /// **'Find nearby Hubs'**
  String get wifi_scan_esp_btn;

  /// No description provided for @wifi_scanning_signal.
  ///
  /// In en, this message translates to:
  /// **'Looking for Hubs…'**
  String get wifi_scanning_signal;

  /// No description provided for @wifi_detected_esp_title.
  ///
  /// In en, this message translates to:
  /// **'Detected ESP32 Signals ({count})'**
  String wifi_detected_esp_title(Object count);

  /// No description provided for @wifi_no_esp_found.
  ///
  /// In en, this message translates to:
  /// **'Move your phone closer to the Hub, check the indicator and scan again.'**
  String get wifi_no_esp_found;

  /// No description provided for @wifi_connect_esp_title.
  ///
  /// In en, this message translates to:
  /// **'Connect to {ssid}'**
  String wifi_connect_esp_title(Object ssid);

  /// No description provided for @wifi_connect_esp_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the hub setup code displayed over USB.'**
  String get wifi_connect_esp_subtitle;

  /// No description provided for @wifi_esp_pass_label.
  ///
  /// In en, this message translates to:
  /// **'Hub setup code'**
  String get wifi_esp_pass_label;

  /// No description provided for @wifi_esp_pass_hint.
  ///
  /// In en, this message translates to:
  /// **'Hub setup code'**
  String get wifi_esp_pass_hint;

  /// No description provided for @wifi_btn_connect_now.
  ///
  /// In en, this message translates to:
  /// **'Connect to Hub'**
  String get wifi_btn_connect_now;

  /// No description provided for @wifi_connecting_in_app.
  ///
  /// In en, this message translates to:
  /// **'Connecting to {ssid}...'**
  String wifi_connecting_in_app(Object ssid);

  /// No description provided for @wifi_connect_success.
  ///
  /// In en, this message translates to:
  /// **'Successfully connected to {ssid}!'**
  String wifi_connect_success(Object ssid);

  /// No description provided for @wifi_connect_failed.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to {ssid}. Please retry or open Phone Settings.'**
  String wifi_connect_failed(Object ssid);

  /// No description provided for @wifi_open_settings_shortcut.
  ///
  /// In en, this message translates to:
  /// **'Open Wi-Fi settings'**
  String get wifi_open_settings_shortcut;

  /// No description provided for @wifi_signal_quality.
  ///
  /// In en, this message translates to:
  /// **'Signal: {rssi} dBm ({quality})'**
  String wifi_signal_quality(Object quality, Object rssi);

  /// No description provided for @wifi_signal_strong.
  ///
  /// In en, this message translates to:
  /// **'Strong'**
  String get wifi_signal_strong;

  /// No description provided for @wifi_signal_medium.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get wifi_signal_medium;

  /// No description provided for @wifi_signal_weak.
  ///
  /// In en, this message translates to:
  /// **'Weak'**
  String get wifi_signal_weak;

  /// No description provided for @wifi_scan_nearby_home_btn.
  ///
  /// In en, this message translates to:
  /// **'Pick from Nearby Wi-Fi'**
  String get wifi_scan_nearby_home_btn;

  /// No description provided for @wifi_select_home_wifi_title.
  ///
  /// In en, this message translates to:
  /// **'Select Home Wi-Fi (2.4GHz)'**
  String get wifi_select_home_wifi_title;

  /// No description provided for @wifi_scanning_home.
  ///
  /// In en, this message translates to:
  /// **'Scanning for home Wi-Fi networks...'**
  String get wifi_scanning_home;

  /// No description provided for @wifi_current_status_title.
  ///
  /// In en, this message translates to:
  /// **'Phone Wi-Fi'**
  String get wifi_current_status_title;

  /// No description provided for @wifi_current_connected_to.
  ///
  /// In en, this message translates to:
  /// **'Connected to: {ssid}'**
  String wifi_current_connected_to(Object ssid);

  /// No description provided for @wifi_current_disconnected.
  ///
  /// In en, this message translates to:
  /// **'Current network unavailable'**
  String get wifi_current_disconnected;

  /// No description provided for @wifi_current_esp_connected.
  ///
  /// In en, this message translates to:
  /// **'Joined setup network'**
  String get wifi_current_esp_connected;

  /// No description provided for @wifi_current_esp_desc.
  ///
  /// In en, this message translates to:
  /// **'Verify the Hub is responding before you continue.'**
  String get wifi_current_esp_desc;

  /// No description provided for @wifi_gps_disabled_warning.
  ///
  /// In en, this message translates to:
  /// **'Location (GPS) is turned off. Android requires Location to scan Wi-Fi signals.'**
  String get wifi_gps_disabled_warning;

  /// No description provided for @wifi_btn_turn_on_gps.
  ///
  /// In en, this message translates to:
  /// **'Turn On Location (GPS)'**
  String get wifi_btn_turn_on_gps;

  /// No description provided for @wifi_adapter_disabled_warning.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi is currently disabled. Please enable Wi-Fi to find ESP32.'**
  String get wifi_adapter_disabled_warning;

  /// No description provided for @wifi_btn_turn_on_wifi.
  ///
  /// In en, this message translates to:
  /// **'Turn On Wi-Fi'**
  String get wifi_btn_turn_on_wifi;

  /// No description provided for @wifi_progress_modal_title.
  ///
  /// In en, this message translates to:
  /// **'Connecting to Hub'**
  String get wifi_progress_modal_title;

  /// No description provided for @wifi_progress_step1_req.
  ///
  /// In en, this message translates to:
  /// **'Requesting Wi-Fi connection ({ssid})...'**
  String wifi_progress_step1_req(Object ssid);

  /// No description provided for @wifi_progress_step2_route.
  ///
  /// In en, this message translates to:
  /// **'Set up the local connection'**
  String get wifi_progress_step2_route;

  /// No description provided for @wifi_progress_step3_handshake.
  ///
  /// In en, this message translates to:
  /// **'Handshaking with ESP32 ({retry}/6)...'**
  String wifi_progress_step3_handshake(Object retry);

  /// No description provided for @wifi_progress_step4_success.
  ///
  /// In en, this message translates to:
  /// **'Hub connected'**
  String get wifi_progress_step4_success;

  /// No description provided for @wifi_progress_step4_desc.
  ///
  /// In en, this message translates to:
  /// **'ESP32 verified (MAC: {mac}). Moving to configuration...'**
  String wifi_progress_step4_desc(Object mac);

  /// No description provided for @wifi_progress_step4_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t connect to the Hub'**
  String get wifi_progress_step4_failed;

  /// No description provided for @wifi_progress_failed_reason.
  ///
  /// In en, this message translates to:
  /// **'Move closer to the Hub, check the setup code and allow Wi-Fi without internet.'**
  String get wifi_progress_failed_reason;

  /// No description provided for @wifi_btn_retry_connect.
  ///
  /// In en, this message translates to:
  /// **'Retry Connection'**
  String get wifi_btn_retry_connect;

  /// No description provided for @wifi_handshake_now_btn.
  ///
  /// In en, this message translates to:
  /// **'Handshake & Verify Now'**
  String get wifi_handshake_now_btn;

  /// No description provided for @wifi_handshake_success.
  ///
  /// In en, this message translates to:
  /// **'Handshake successful with ESP32 (MAC: {mac})!'**
  String wifi_handshake_success(Object mac);

  /// No description provided for @wifi_handshake_failed.
  ///
  /// In en, this message translates to:
  /// **'The Hub hasn’t responded. Check the Hub’s Wi-Fi and try again.'**
  String get wifi_handshake_failed;

  /// No description provided for @restart_hub_title.
  ///
  /// In en, this message translates to:
  /// **'Restart ESP32 Hub'**
  String get restart_hub_title;

  /// No description provided for @restart_hub_desc.
  ///
  /// In en, this message translates to:
  /// **'Send remote reboot signal to MCU'**
  String get restart_hub_desc;

  /// No description provided for @restart_hub_confirm_title.
  ///
  /// In en, this message translates to:
  /// **'Restart Central Hub ESP32?'**
  String get restart_hub_confirm_title;

  /// No description provided for @restart_hub_confirm_desc.
  ///
  /// In en, this message translates to:
  /// **'The system will send a remote reboot signal to ESP32. Connections and devices may be temporarily interrupted for 5-10 seconds.'**
  String get restart_hub_confirm_desc;

  /// No description provided for @restart_hub_offline_err.
  ///
  /// In en, this message translates to:
  /// **'ESP32 Hub is currently offline. Cannot receive remote reboot command.'**
  String get restart_hub_offline_err;

  /// No description provided for @restart_hub_success_title.
  ///
  /// In en, this message translates to:
  /// **'Reboot Command Sent'**
  String get restart_hub_success_title;

  /// No description provided for @restart_hub_success_desc.
  ///
  /// In en, this message translates to:
  /// **'ESP32 Hub received command and is restarting. The system will automatically reconnect when ready.'**
  String get restart_hub_success_desc;

  /// No description provided for @unlink_hub_menu_title.
  ///
  /// In en, this message translates to:
  /// **'Unlink Hub'**
  String get unlink_hub_menu_title;

  /// No description provided for @unlink_hub_confirm_title.
  ///
  /// In en, this message translates to:
  /// **'Confirm Wipe & Unlink Hub?'**
  String get unlink_hub_confirm_title;

  /// No description provided for @unlink_hub_confirm_desc.
  ///
  /// In en, this message translates to:
  /// **'This command will send a signal to wipe configuration (/config.json) on ESP32, turn off all relays, and reboot ESP32 into AP setup mode.'**
  String get unlink_hub_confirm_desc;

  /// No description provided for @unlink_hub_offline_warning.
  ///
  /// In en, this message translates to:
  /// **'ESP32 Hub is offline. For security and remote chip data wipe (Factory Reset), the Hub must be Online.'**
  String get unlink_hub_offline_warning;

  /// No description provided for @unlink_hub_success_title.
  ///
  /// In en, this message translates to:
  /// **'Hub Unlinked Successfully'**
  String get unlink_hub_success_title;

  /// No description provided for @unlink_hub_success_desc.
  ///
  /// In en, this message translates to:
  /// **'Remote Reset command sent to ESP32. Device wiped configuration and is rebooting into AP Setup mode.'**
  String get unlink_hub_success_desc;

  /// No description provided for @err_duplicate_gpio.
  ///
  /// In en, this message translates to:
  /// **'GPIO pin {pin} is already assigned to device \'{name}\'. Please choose another pin!'**
  String err_duplicate_gpio(Object name, Object pin);

  /// No description provided for @err_duplicate_name_room.
  ///
  /// In en, this message translates to:
  /// **'Device name \'{name}\' already exists in {room}. Please choose a different name!'**
  String err_duplicate_name_room(Object name, Object room);

  /// No description provided for @mapping_saved_title.
  ///
  /// In en, this message translates to:
  /// **'Device Mapping Saved'**
  String get mapping_saved_title;

  /// No description provided for @mapping_saved_desc.
  ///
  /// In en, this message translates to:
  /// **'All device, room, and GPIO mappings have been synced to Cloud and reloaded to ESP32 Hub.'**
  String get mapping_saved_desc;

  /// No description provided for @hub_status_title.
  ///
  /// In en, this message translates to:
  /// **'Hub Connection Status'**
  String get hub_status_title;

  /// No description provided for @hub_status_subtitle.
  ///
  /// In en, this message translates to:
  /// **'3-Tier Link Monitoring: Local LAN, BLE & Cloud'**
  String get hub_status_subtitle;

  /// No description provided for @hub_status_unlinked.
  ///
  /// In en, this message translates to:
  /// **'UNLINKED HUB'**
  String get hub_status_unlinked;

  /// No description provided for @hub_status_unlinked_desc.
  ///
  /// In en, this message translates to:
  /// **'Please link your ESP32 hardware in Settings.'**
  String get hub_status_unlinked_desc;

  /// No description provided for @hub_mode_lan.
  ///
  /// In en, this message translates to:
  /// **'ACTIVE: LOCAL LAN ⚡'**
  String get hub_mode_lan;

  /// No description provided for @hub_mode_ble.
  ///
  /// In en, this message translates to:
  /// **'ACTIVE: BLUETOOTH LE 📱'**
  String get hub_mode_ble;

  /// No description provided for @hub_mode_cloud.
  ///
  /// In en, this message translates to:
  /// **'ACTIVE: CLOUD ☁'**
  String get hub_mode_cloud;

  /// No description provided for @hub_mode_offline.
  ///
  /// In en, this message translates to:
  /// **'OFFLINE'**
  String get hub_mode_offline;

  /// No description provided for @hub_desc_lan.
  ///
  /// In en, this message translates to:
  /// **'Controlling directly via high-speed local Wi-Fi. Independent of Internet connection.'**
  String get hub_desc_lan;

  /// No description provided for @hub_desc_ble.
  ///
  /// In en, this message translates to:
  /// **'Connected via background Bluetooth Low Energy (Zero-Touch). Operates seamlessly even if Wi-Fi Router loses power!'**
  String get hub_desc_ble;

  /// No description provided for @hub_desc_cloud.
  ///
  /// In en, this message translates to:
  /// **'Controlling via MQTT Cloud while away from home. Full remote control from anywhere.'**
  String get hub_desc_cloud;

  /// No description provided for @hub_desc_offline.
  ///
  /// In en, this message translates to:
  /// **'Hub not reachable via LAN, BLE, or Cloud. Please check power supply to the Hub.'**
  String get hub_desc_offline;

  /// No description provided for @hub_channel_lan_title.
  ///
  /// In en, this message translates to:
  /// **'Local Area Network (LAN)'**
  String get hub_channel_lan_title;

  /// No description provided for @hub_channel_ble_title.
  ///
  /// In en, this message translates to:
  /// **'Background Bluetooth LE'**
  String get hub_channel_ble_title;

  /// No description provided for @hub_channel_cloud_title.
  ///
  /// In en, this message translates to:
  /// **'Cloud MQTT (TLS 8883)'**
  String get hub_channel_cloud_title;

  /// No description provided for @hub_ready_lan.
  ///
  /// In en, this message translates to:
  /// **'Fastest ⚡ (~5ms)'**
  String get hub_ready_lan;

  /// No description provided for @hub_ready_ble.
  ///
  /// In en, this message translates to:
  /// **'Direct 📱 (~15ms)'**
  String get hub_ready_ble;

  /// No description provided for @hub_ready_cloud.
  ///
  /// In en, this message translates to:
  /// **'Remote ☁ (~200ms)'**
  String get hub_ready_cloud;

  /// No description provided for @hub_channel_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get hub_channel_unavailable;

  /// No description provided for @hub_btn_diagnose.
  ///
  /// In en, this message translates to:
  /// **'Diagnose & Re-scan'**
  String get hub_btn_diagnose;

  /// No description provided for @hub_diagnosing.
  ///
  /// In en, this message translates to:
  /// **'Scanning LAN & BLE...'**
  String get hub_diagnosing;

  /// No description provided for @hub_ble_gatt_secured.
  ///
  /// In en, this message translates to:
  /// **'GATT Service: 19b10000... 🔐 (Secured)'**
  String get hub_ble_gatt_secured;

  /// No description provided for @hub_ble_gatt_verifying.
  ///
  /// In en, this message translates to:
  /// **'GATT Service: 19b10000... (Verifying Key...)'**
  String get hub_ble_gatt_verifying;

  /// No description provided for @hub_ble_key_ready.
  ///
  /// In en, this message translates to:
  /// **'Key 🔐 Ready'**
  String get hub_ble_key_ready;

  /// No description provided for @hub_ble_key_waiting.
  ///
  /// In en, this message translates to:
  /// **'Awaiting Auth'**
  String get hub_ble_key_waiting;

  /// No description provided for @hub_toast_lan_found.
  ///
  /// In en, this message translates to:
  /// **'Found Hub at IP: {ip} ⚡'**
  String hub_toast_lan_found(Object ip);

  /// No description provided for @hub_toast_ble_connected.
  ///
  /// In en, this message translates to:
  /// **'Connected directly via background Bluetooth LE 📱'**
  String get hub_toast_ble_connected;

  /// No description provided for @hub_toast_cloud_fallback.
  ///
  /// In en, this message translates to:
  /// **'No local connection found, maintaining Cloud mode.'**
  String get hub_toast_cloud_fallback;

  /// No description provided for @hub_ota_title.
  ///
  /// In en, this message translates to:
  /// **'Update Hub firmware'**
  String get hub_ota_title;

  /// No description provided for @hub_ota_desc.
  ///
  /// In en, this message translates to:
  /// **'Update system firmware for microcontroller'**
  String get hub_ota_desc;

  /// No description provided for @hub_ota_updating.
  ///
  /// In en, this message translates to:
  /// **'Flashing new Firmware...'**
  String get hub_ota_updating;

  /// No description provided for @hub_ota_success.
  ///
  /// In en, this message translates to:
  /// **'Firmware upgraded successfully!'**
  String get hub_ota_success;

  /// No description provided for @admin_verify_title.
  ///
  /// In en, this message translates to:
  /// **'Verify Admin Password'**
  String get admin_verify_title;

  /// No description provided for @admin_verify_desc.
  ///
  /// In en, this message translates to:
  /// **'Please enter ESP32 Hub admin password to authorize technical operations.'**
  String get admin_verify_desc;

  /// No description provided for @admin_pass_default_hint.
  ///
  /// In en, this message translates to:
  /// **'Enter the Hub administrator password'**
  String get admin_pass_default_hint;

  /// No description provided for @btn_connect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get btn_connect;

  /// No description provided for @device.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get device;

  /// No description provided for @info.
  ///
  /// In en, this message translates to:
  /// **'Information'**
  String get info;

  /// No description provided for @gpio_conflict_title.
  ///
  /// In en, this message translates to:
  /// **'GPIO Pin Conflict'**
  String get gpio_conflict_title;

  /// No description provided for @room_name_conflict_title.
  ///
  /// In en, this message translates to:
  /// **'Duplicate Device Name in Room'**
  String get room_name_conflict_title;

  /// No description provided for @offline_saved_title.
  ///
  /// In en, this message translates to:
  /// **'Saved Offline'**
  String get offline_saved_title;

  /// No description provided for @custom_room_hint.
  ///
  /// In en, this message translates to:
  /// **'Enter custom room name (e.g. Gym Room)'**
  String get custom_room_hint;

  /// No description provided for @err_empty_custom_room.
  ///
  /// In en, this message translates to:
  /// **'Please enter a custom room name'**
  String get err_empty_custom_room;

  /// No description provided for @err_duplicate_dev_id.
  ///
  /// In en, this message translates to:
  /// **'Device ID already exists'**
  String get err_duplicate_dev_id;

  /// No description provided for @btn_start_upgrade.
  ///
  /// In en, this message translates to:
  /// **'Start update'**
  String get btn_start_upgrade;

  /// No description provided for @btn_understood.
  ///
  /// In en, this message translates to:
  /// **'Understood'**
  String get btn_understood;

  /// No description provided for @btn_retry_connection.
  ///
  /// In en, this message translates to:
  /// **'Retry Connection'**
  String get btn_retry_connection;

  /// No description provided for @btn_send_test.
  ///
  /// In en, this message translates to:
  /// **'Send Test'**
  String get btn_send_test;

  /// No description provided for @choose_color.
  ///
  /// In en, this message translates to:
  /// **'Choose Color'**
  String get choose_color;

  /// No description provided for @reconfig_wifi_mqtt.
  ///
  /// In en, this message translates to:
  /// **'Reconfigure Wi-Fi & MQTT'**
  String get reconfig_wifi_mqtt;

  /// No description provided for @setup_steps_title.
  ///
  /// In en, this message translates to:
  /// **'Steps to perform:'**
  String get setup_steps_title;

  /// No description provided for @setup_step_1.
  ///
  /// In en, this message translates to:
  /// **'1. Power on the ESP32 Hub (LED flashes indicating config mode).'**
  String get setup_step_1;

  /// No description provided for @setup_step_2.
  ///
  /// In en, this message translates to:
  /// **'2. Select Wi-Fi network and connect securely.'**
  String get setup_step_2;

  /// No description provided for @setup_step_3.
  ///
  /// In en, this message translates to:
  /// **'3. After connecting successfully, system automatically transitions to provisioning.'**
  String get setup_step_3;

  /// No description provided for @version_changelog_title.
  ///
  /// In en, this message translates to:
  /// **'Release history'**
  String get version_changelog_title;

  /// No description provided for @version_changelog_desc.
  ///
  /// In en, this message translates to:
  /// **'View details of changes in the latest release'**
  String get version_changelog_desc;

  /// No description provided for @whats_new_in_version.
  ///
  /// In en, this message translates to:
  /// **'What’s new'**
  String get whats_new_in_version;

  /// No description provided for @version_history_title.
  ///
  /// In en, this message translates to:
  /// **'Version History'**
  String get version_history_title;

  /// No description provided for @latest_version_badge.
  ///
  /// In en, this message translates to:
  /// **'Latest Version'**
  String get latest_version_badge;

  /// No description provided for @update_available_badge.
  ///
  /// In en, this message translates to:
  /// **'Update Available'**
  String get update_available_badge;

  /// No description provided for @btn_check_again.
  ///
  /// In en, this message translates to:
  /// **'Check Again'**
  String get btn_check_again;

  /// No description provided for @you_are_up_to_date.
  ///
  /// In en, this message translates to:
  /// **'Your app is up to date and running the latest stable release.'**
  String get you_are_up_to_date;

  /// No description provided for @technical_info_title.
  ///
  /// In en, this message translates to:
  /// **'Technical Details'**
  String get technical_info_title;

  /// No description provided for @perm_view_activate_only.
  ///
  /// In en, this message translates to:
  /// **'View & activate only'**
  String get perm_view_activate_only;

  /// No description provided for @device_permissions_title.
  ///
  /// In en, this message translates to:
  /// **'Device Permissions'**
  String get device_permissions_title;

  /// No description provided for @reauth_security_title.
  ///
  /// In en, this message translates to:
  /// **'Security Verification'**
  String get reauth_security_title;

  /// No description provided for @reauth_with_google.
  ///
  /// In en, this message translates to:
  /// **'Verify with Google'**
  String get reauth_with_google;

  /// No description provided for @reauth_via_sms.
  ///
  /// In en, this message translates to:
  /// **'Verify via SMS'**
  String get reauth_via_sms;

  /// No description provided for @reauth_password_title.
  ///
  /// In en, this message translates to:
  /// **'Password Verification'**
  String get reauth_password_title;

  /// No description provided for @build_number_label.
  ///
  /// In en, this message translates to:
  /// **'Build number'**
  String get build_number_label;

  /// No description provided for @release_date_label.
  ///
  /// In en, this message translates to:
  /// **'Release Date'**
  String get release_date_label;

  /// No description provided for @package_name_label.
  ///
  /// In en, this message translates to:
  /// **'Package Name'**
  String get package_name_label;

  /// No description provided for @target_platform_label.
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get target_platform_label;

  /// No description provided for @empty_esp_limit_title.
  ///
  /// In en, this message translates to:
  /// **'Unlinked ESP32 Home Exists'**
  String get empty_esp_limit_title;

  /// No description provided for @empty_esp_limit_desc.
  ///
  /// In en, this message translates to:
  /// **'You have a home \"{name}\" that does not have an ESP32 set up.\n\nEach account can only have at most 1 unlinked ESP32 home. Would you like to set up ESP32 for this home now?'**
  String empty_esp_limit_desc(Object name);

  /// No description provided for @btn_setup_esp_now.
  ///
  /// In en, this message translates to:
  /// **'Set up ESP32 Now'**
  String get btn_setup_esp_now;

  /// No description provided for @btn_create_and_setup_esp.
  ///
  /// In en, this message translates to:
  /// **'Create & Set up ESP32'**
  String get btn_create_and_setup_esp;

  /// No description provided for @create_home_then_setup_desc.
  ///
  /// In en, this message translates to:
  /// **'After naming the home, the app will automatically transition to the ESP32 pairing and Wi-Fi setup wizard.'**
  String get create_home_then_setup_desc;

  /// No description provided for @wifi_pairing_timeout_3min.
  ///
  /// In en, this message translates to:
  /// **'Connection timed out (3 minutes). Please check your Wi-Fi credentials or router distance.'**
  String get wifi_pairing_timeout_3min;

  /// No description provided for @wifi_waiting_handshake_signal.
  ///
  /// In en, this message translates to:
  /// **'Waiting for initial Hub signal via Cloud...'**
  String get wifi_waiting_handshake_signal;

  /// No description provided for @wifi_sending_ack_signal.
  ///
  /// In en, this message translates to:
  /// **'Hub signal detected! Sending activation response...'**
  String get wifi_sending_ack_signal;

  /// No description provided for @wifi_setup_completed_unlock.
  ///
  /// In en, this message translates to:
  /// **'Setup completed! Hub features fully unlocked.'**
  String get wifi_setup_completed_unlock;

  /// No description provided for @wifi_navigating_to_add_devices.
  ///
  /// In en, this message translates to:
  /// **'Transitioning to Add Devices...'**
  String get wifi_navigating_to_add_devices;

  /// No description provided for @wifi_time_remaining.
  ///
  /// In en, this message translates to:
  /// **'Time remaining: {time}'**
  String wifi_time_remaining(Object time);

  /// No description provided for @wifi_btn_add_devices.
  ///
  /// In en, this message translates to:
  /// **'Add Devices (Device Mapping)'**
  String get wifi_btn_add_devices;

  /// No description provided for @btn_add_home.
  ///
  /// In en, this message translates to:
  /// **'Add New Home'**
  String get btn_add_home;

  /// No description provided for @sub_home.
  ///
  /// In en, this message translates to:
  /// **'Sub Home'**
  String get sub_home;

  /// No description provided for @primary_home.
  ///
  /// In en, this message translates to:
  /// **'Primary Home'**
  String get primary_home;

  /// No description provided for @rename_home.
  ///
  /// In en, this message translates to:
  /// **'Rename Home'**
  String get rename_home;

  /// No description provided for @delete_home.
  ///
  /// In en, this message translates to:
  /// **'Delete Home'**
  String get delete_home;

  /// No description provided for @multi_home_tip.
  ///
  /// In en, this message translates to:
  /// **'Tap a home to activate and control its corresponding devices.'**
  String get multi_home_tip;

  /// No description provided for @create_new_home.
  ///
  /// In en, this message translates to:
  /// **'Create New Home'**
  String get create_new_home;

  /// No description provided for @enter_home_name.
  ///
  /// In en, this message translates to:
  /// **'Enter Home Name'**
  String get enter_home_name;

  /// No description provided for @hint_home_name.
  ///
  /// In en, this message translates to:
  /// **'E.g., Private House, Apartment, Villa...'**
  String get hint_home_name;

  /// No description provided for @err_empty_home_name.
  ///
  /// In en, this message translates to:
  /// **'Please enter home name'**
  String get err_empty_home_name;

  /// No description provided for @created_home_success.
  ///
  /// In en, this message translates to:
  /// **'Created new home successfully'**
  String get created_home_success;

  /// No description provided for @err_create_home_failed.
  ///
  /// In en, this message translates to:
  /// **'Failed to create new home. Please try again!'**
  String get err_create_home_failed;

  /// No description provided for @hint_new_home_name.
  ///
  /// In en, this message translates to:
  /// **'Enter new home name'**
  String get hint_new_home_name;

  /// No description provided for @msg_rename_home_success.
  ///
  /// In en, this message translates to:
  /// **'Renamed home successfully'**
  String get msg_rename_home_success;

  /// No description provided for @err_rename_home.
  ///
  /// In en, this message translates to:
  /// **'Failed to rename home. Please try again!'**
  String get err_rename_home;

  /// No description provided for @delete_home_confirm_title.
  ///
  /// In en, this message translates to:
  /// **'Confirm Delete Home?'**
  String get delete_home_confirm_title;

  /// No description provided for @delete_home_confirm_desc.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete home \"{name}\"? All linked device data will be removed from your account.'**
  String delete_home_confirm_desc(Object name);

  /// No description provided for @msg_delete_home_success.
  ///
  /// In en, this message translates to:
  /// **'Deleted home successfully'**
  String get msg_delete_home_success;

  /// No description provided for @err_delete_home.
  ///
  /// In en, this message translates to:
  /// **'Failed to delete home. Please try again!'**
  String get err_delete_home;

  /// No description provided for @devices_selected.
  ///
  /// In en, this message translates to:
  /// **'devices selected'**
  String get devices_selected;

  /// No description provided for @manage_homes.
  ///
  /// In en, this message translates to:
  /// **'Manage Homes'**
  String get manage_homes;

  /// No description provided for @homes_count.
  ///
  /// In en, this message translates to:
  /// **'{count} homes'**
  String homes_count(Object count);

  /// No description provided for @manage_sub_home_title.
  ///
  /// In en, this message translates to:
  /// **'Manage Sub Home'**
  String get manage_sub_home_title;

  /// No description provided for @delete_this_sub_home.
  ///
  /// In en, this message translates to:
  /// **'Delete This Sub Home'**
  String get delete_this_sub_home;

  /// No description provided for @wifi_cancel_pairing_title.
  ///
  /// In en, this message translates to:
  /// **'Cancel Pairing Process?'**
  String get wifi_cancel_pairing_title;

  /// No description provided for @wifi_cancel_pairing_desc.
  ///
  /// In en, this message translates to:
  /// **'Setup is incomplete. If you leave, you’ll need to pair again.'**
  String get wifi_cancel_pairing_desc;

  /// No description provided for @home_customization_title.
  ///
  /// In en, this message translates to:
  /// **'Home Properties & Rules'**
  String get home_customization_title;

  /// No description provided for @home_type_title.
  ///
  /// In en, this message translates to:
  /// **'Home Type:'**
  String get home_type_title;

  /// No description provided for @home_icon_title.
  ///
  /// In en, this message translates to:
  /// **'Recognition Icon:'**
  String get home_icon_title;

  /// No description provided for @home_color_title.
  ///
  /// In en, this message translates to:
  /// **'Theme Color:'**
  String get home_color_title;

  /// No description provided for @home_rules_title.
  ///
  /// In en, this message translates to:
  /// **'Home Attribute Rules:'**
  String get home_rules_title;

  /// No description provided for @home_rules_desc.
  ///
  /// In en, this message translates to:
  /// **'Enable smart behavioral rules automatically applied specifically to this home:'**
  String get home_rules_desc;

  /// No description provided for @home_props_saved.
  ///
  /// In en, this message translates to:
  /// **'Saved home properties and rule sets successfully!'**
  String get home_props_saved;

  /// No description provided for @err_save_home_props.
  ///
  /// In en, this message translates to:
  /// **'Failed to save home properties. Please try again!'**
  String get err_save_home_props;

  /// No description provided for @home_type_townhouse.
  ///
  /// In en, this message translates to:
  /// **'Townhouse'**
  String get home_type_townhouse;

  /// No description provided for @home_type_apartment.
  ///
  /// In en, this message translates to:
  /// **'Apartment'**
  String get home_type_apartment;

  /// No description provided for @home_type_villa.
  ///
  /// In en, this message translates to:
  /// **'Villa'**
  String get home_type_villa;

  /// No description provided for @home_type_countryside.
  ///
  /// In en, this message translates to:
  /// **'Countryside Home'**
  String get home_type_countryside;

  /// No description provided for @home_type_office.
  ///
  /// In en, this message translates to:
  /// **'Office'**
  String get home_type_office;

  /// No description provided for @home_type_store.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get home_type_store;

  /// No description provided for @rule_night_security_title.
  ///
  /// In en, this message translates to:
  /// **'Night Security Protection'**
  String get rule_night_security_title;

  /// No description provided for @rule_night_security_desc.
  ///
  /// In en, this message translates to:
  /// **'Automatically activate sensor monitoring & door lock after 23:00. Alarm immediately on intrusion.'**
  String get rule_night_security_desc;

  /// No description provided for @rule_energy_saving_title.
  ///
  /// In en, this message translates to:
  /// **'Energy Saving When Away'**
  String get rule_energy_saving_title;

  /// No description provided for @rule_energy_saving_desc.
  ///
  /// In en, this message translates to:
  /// **'Automatically turn off AC, water heater and high loads when leaving home.'**
  String get rule_energy_saving_desc;

  /// No description provided for @rule_outdoor_lighting_title.
  ///
  /// In en, this message translates to:
  /// **'Automatic Outdoor Lighting'**
  String get rule_outdoor_lighting_title;

  /// No description provided for @rule_outdoor_lighting_desc.
  ///
  /// In en, this message translates to:
  /// **'Turn on garden, balcony or signboard lights from 18:00 to 23:00 daily.'**
  String get rule_outdoor_lighting_desc;

  /// No description provided for @rule_fire_gas_priority_title.
  ///
  /// In en, this message translates to:
  /// **'Fire & Gas Priority Alarm'**
  String get rule_fire_gas_priority_title;

  /// No description provided for @rule_fire_gas_priority_desc.
  ///
  /// In en, this message translates to:
  /// **'Sound maximum siren and push urgent alerts even when phone is in Do Not Disturb.'**
  String get rule_fire_gas_priority_desc;

  /// No description provided for @rule_office_workhours_title.
  ///
  /// In en, this message translates to:
  /// **'Office Working Hours (08:00 - 18:00)'**
  String get rule_office_workhours_title;

  /// No description provided for @rule_office_workhours_desc.
  ///
  /// In en, this message translates to:
  /// **'Maintain standard working lighting and stabilize AC at 25°C during business hours.'**
  String get rule_office_workhours_desc;

  /// No description provided for @rule_vacation_simulation_title.
  ///
  /// In en, this message translates to:
  /// **'Vacation Presence Simulation'**
  String get rule_vacation_simulation_title;

  /// No description provided for @rule_vacation_simulation_desc.
  ///
  /// In en, this message translates to:
  /// **'Randomly toggle select lights in the evening to deter burglars during travels.'**
  String get rule_vacation_simulation_desc;

  /// No description provided for @rule_quiet_hours_title.
  ///
  /// In en, this message translates to:
  /// **'Quiet Sleep Hours (22:00 - 06:00)'**
  String get rule_quiet_hours_title;

  /// No description provided for @rule_quiet_hours_desc.
  ///
  /// In en, this message translates to:
  /// **'Dim hallway night lights to 20% and mute chime beeps to preserve sleep.'**
  String get rule_quiet_hours_desc;

  /// No description provided for @scene_tap_to_change_icon.
  ///
  /// In en, this message translates to:
  /// **'Tap to change icon'**
  String get scene_tap_to_change_icon;

  /// No description provided for @scene_action_keep.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get scene_action_keep;

  /// No description provided for @scene_action_turn_on.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get scene_action_turn_on;

  /// No description provided for @scene_action_turn_off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get scene_action_turn_off;

  /// No description provided for @scene_setup_device_state.
  ///
  /// In en, this message translates to:
  /// **'Configure device states in this scene'**
  String get scene_setup_device_state;

  /// No description provided for @schedule_auto_desc.
  ///
  /// In en, this message translates to:
  /// **'Automatically activate devices at set times'**
  String get schedule_auto_desc;

  /// No description provided for @schedule_activity_duration.
  ///
  /// In en, this message translates to:
  /// **'Estimated active duration'**
  String get schedule_activity_duration;

  /// No description provided for @schedule_tap_to_change.
  ///
  /// In en, this message translates to:
  /// **'Tap to change'**
  String get schedule_tap_to_change;

  /// No description provided for @schedule_preset_all.
  ///
  /// In en, this message translates to:
  /// **'All week'**
  String get schedule_preset_all;

  /// No description provided for @schedule_preset_weekdays.
  ///
  /// In en, this message translates to:
  /// **'Mon - Fri'**
  String get schedule_preset_weekdays;

  /// No description provided for @schedule_preset_weekends.
  ///
  /// In en, this message translates to:
  /// **'Weekend'**
  String get schedule_preset_weekends;

  /// No description provided for @schedule_shared_hint.
  ///
  /// In en, this message translates to:
  /// **'All household members can view this schedule'**
  String get schedule_shared_hint;

  /// No description provided for @schedule_author.
  ///
  /// In en, this message translates to:
  /// **'Creator'**
  String get schedule_author;

  /// No description provided for @action_turn_off.
  ///
  /// In en, this message translates to:
  /// **'Turn Off'**
  String get action_turn_off;

  /// No description provided for @action_turn_on.
  ///
  /// In en, this message translates to:
  /// **'Turn On'**
  String get action_turn_on;

  /// No description provided for @no_permission_device.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to control this device'**
  String get no_permission_device;

  /// No description provided for @sec_linked_info.
  ///
  /// In en, this message translates to:
  /// **'Linked accounts'**
  String get sec_linked_info;

  /// No description provided for @show_sensitive_info.
  ///
  /// In en, this message translates to:
  /// **'Show sensitive information'**
  String get show_sensitive_info;

  /// No description provided for @hide_sensitive_info.
  ///
  /// In en, this message translates to:
  /// **'Hide sensitive information'**
  String get hide_sensitive_info;

  /// No description provided for @timer_quick_title.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get timer_quick_title;

  /// No description provided for @timer_quick_after.
  ///
  /// In en, this message translates to:
  /// **'quickly after:'**
  String get timer_quick_after;

  /// No description provided for @gpio_conflict_msg.
  ///
  /// In en, this message translates to:
  /// **'GPIO Pin {pin} is assigned to multiple devices:'**
  String gpio_conflict_msg(Object pin);

  /// No description provided for @device_name_conflict_title.
  ///
  /// In en, this message translates to:
  /// **'Device Name Conflict'**
  String get device_name_conflict_title;

  /// No description provided for @device_name_conflict_msg.
  ///
  /// In en, this message translates to:
  /// **'Room {room} has multiple devices named {name}'**
  String device_name_conflict_msg(Object name, Object room);

  /// No description provided for @delete_device_confirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete device \"{name}\"?'**
  String delete_device_confirm(Object name);

  /// No description provided for @member_disabled_msg.
  ///
  /// In en, this message translates to:
  /// **'Your account control permissions have been temporarily locked by the Owner!'**
  String get member_disabled_msg;

  /// No description provided for @timer_single_device.
  ///
  /// In en, this message translates to:
  /// **'Default: 1 device'**
  String get timer_single_device;

  /// No description provided for @timer_multi_device.
  ///
  /// In en, this message translates to:
  /// **'Multiple devices'**
  String get timer_multi_device;

  /// No description provided for @invite_pending_confirm.
  ///
  /// In en, this message translates to:
  /// **'Waiting for recipient to confirm...'**
  String get invite_pending_confirm;

  /// No description provided for @quick_timer_custom_title.
  ///
  /// In en, this message translates to:
  /// **'Custom timer duration...'**
  String get quick_timer_custom_title;

  /// No description provided for @quick_timer_enter_minutes.
  ///
  /// In en, this message translates to:
  /// **'Enter minutes for timer:'**
  String get quick_timer_enter_minutes;

  /// No description provided for @quick_timer_invalid_minutes.
  ///
  /// In en, this message translates to:
  /// **'Please enter valid minutes (1 - 1440)'**
  String get quick_timer_invalid_minutes;

  /// No description provided for @periodic_schedule.
  ///
  /// In en, this message translates to:
  /// **'Periodic Schedule'**
  String get periodic_schedule;

  /// No description provided for @periodic_schedule_desc.
  ///
  /// In en, this message translates to:
  /// **'Automatically toggle on/off repeating weekly'**
  String get periodic_schedule_desc;

  /// No description provided for @theme_preset_title.
  ///
  /// In en, this message translates to:
  /// **'Color Themes'**
  String get theme_preset_title;

  /// No description provided for @theme_preset_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Customize full-app smart ambient palette to your style'**
  String get theme_preset_subtitle;

  /// No description provided for @theme_preset_emerald.
  ///
  /// In en, this message translates to:
  /// **'Emerald'**
  String get theme_preset_emerald;

  /// No description provided for @theme_preset_sapphire.
  ///
  /// In en, this message translates to:
  /// **'Sapphire'**
  String get theme_preset_sapphire;

  /// No description provided for @theme_preset_amethyst.
  ///
  /// In en, this message translates to:
  /// **'Amethyst'**
  String get theme_preset_amethyst;

  /// No description provided for @theme_preset_gold.
  ///
  /// In en, this message translates to:
  /// **'Amber'**
  String get theme_preset_gold;

  /// No description provided for @theme_preset_ruby.
  ///
  /// In en, this message translates to:
  /// **'Ruby'**
  String get theme_preset_ruby;

  /// No description provided for @theme_preset_cyber.
  ///
  /// In en, this message translates to:
  /// **'Titanium'**
  String get theme_preset_cyber;

  /// No description provided for @room_all.
  ///
  /// In en, this message translates to:
  /// **'All Rooms'**
  String get room_all;

  /// No description provided for @automation_hub_title.
  ///
  /// In en, this message translates to:
  /// **'Automation Hub'**
  String get automation_hub_title;

  /// No description provided for @quick_scenes.
  ///
  /// In en, this message translates to:
  /// **'Quick Scenes'**
  String get quick_scenes;

  /// No description provided for @see_all.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get see_all;

  /// No description provided for @custom_duration.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get custom_duration;

  /// No description provided for @ui_error_title.
  ///
  /// In en, this message translates to:
  /// **'Interface Error'**
  String get ui_error_title;

  /// No description provided for @ui_error_desc.
  ///
  /// In en, this message translates to:
  /// **'A component encountered a temporary issue. Please restart the app.'**
  String get ui_error_desc;

  /// No description provided for @anomaly_banner_title.
  ///
  /// In en, this message translates to:
  /// **'HARDWARE SAFETY ALERT'**
  String get anomaly_banner_title;

  /// No description provided for @anomaly_locked_pill.
  ///
  /// In en, this message translates to:
  /// **'Locked {seconds}s'**
  String anomaly_locked_pill(String seconds);

  /// No description provided for @anomaly_tripped_msg.
  ///
  /// In en, this message translates to:
  /// **'Safety alert: Relay {pin} ({name}) emergency tripped due to chattering/short circuit. Safety locked for 30s.'**
  String anomaly_tripped_msg(String pin, String name);

  /// No description provided for @anomaly_unlocked_title.
  ///
  /// In en, this message translates to:
  /// **'Safety Lock Released'**
  String get anomaly_unlocked_title;

  /// No description provided for @anomaly_unlocked_desc.
  ///
  /// In en, this message translates to:
  /// **'Relay {pin} ({name}) completed 30s safety lock and is ready.'**
  String anomaly_unlocked_desc(String pin, String name);

  /// No description provided for @anomaly_relay_locked_title.
  ///
  /// In en, this message translates to:
  /// **'Relay safety locked'**
  String get anomaly_relay_locked_title;

  /// No description provided for @anomaly_relay_locked_desc.
  ///
  /// In en, this message translates to:
  /// **'Relay {pin} ({name}) is in overload protection ({seconds}s left). Please wait!'**
  String anomaly_relay_locked_desc(String pin, String name, String seconds);

  /// No description provided for @anomaly_more_locked.
  ///
  /// In en, this message translates to:
  /// **'+ {count} more relay(s) are also safety locked'**
  String anomaly_more_locked(String count);

  /// No description provided for @hub_latency_label.
  ///
  /// In en, this message translates to:
  /// **'Latency: {latency}'**
  String hub_latency_label(String latency);

  /// No description provided for @hub_lan_no_ip.
  ///
  /// In en, this message translates to:
  /// **'Hub IP not detected'**
  String get hub_lan_no_ip;

  /// No description provided for @hub_ble_secured_suffix.
  ///
  /// In en, this message translates to:
  /// **'{info} (Key Secured)'**
  String hub_ble_secured_suffix(String info);

  /// No description provided for @hub_ble_ready_ondemand.
  ///
  /// In en, this message translates to:
  /// **'Ready (Connect-on-Demand & auto-yield)'**
  String get hub_ble_ready_ondemand;

  /// No description provided for @hub_ble_ready_simple.
  ///
  /// In en, this message translates to:
  /// **'Ready (Connect-on-Demand)'**
  String get hub_ble_ready_simple;

  /// No description provided for @hub_ble_backup_desc.
  ///
  /// In en, this message translates to:
  /// **'Background backup when Wi-Fi router loses power'**
  String get hub_ble_backup_desc;

  /// No description provided for @hub_ble_ready_short.
  ///
  /// In en, this message translates to:
  /// **'Ready ⚡'**
  String get hub_ble_ready_short;

  /// No description provided for @hub_broker_unconfigured.
  ///
  /// In en, this message translates to:
  /// **'Broker not configured'**
  String get hub_broker_unconfigured;

  /// No description provided for @quick_timer_set_success.
  ///
  /// In en, this message translates to:
  /// **'Timer set to {action} {name} in {minutes} min'**
  String quick_timer_set_success(String action, String name, String minutes);

  /// No description provided for @hours_short.
  ///
  /// In en, this message translates to:
  /// **'h'**
  String get hours_short;

  /// No description provided for @minutes_short.
  ///
  /// In en, this message translates to:
  /// **'m'**
  String get minutes_short;

  /// No description provided for @disabled_desc_detailed.
  ///
  /// In en, this message translates to:
  /// **'Your account is temporarily disabled or devices in this home are offline.'**
  String get disabled_desc_detailed;

  /// No description provided for @btn_switch_other_home.
  ///
  /// In en, this message translates to:
  /// **'Switch to another home'**
  String get btn_switch_other_home;

  /// No description provided for @btn_manage_members_perms.
  ///
  /// In en, this message translates to:
  /// **'Manage Members & Permissions'**
  String get btn_manage_members_perms;

  /// No description provided for @btn_reconfig_hub_wifi.
  ///
  /// In en, this message translates to:
  /// **'Reconfigure Hub Wi-Fi'**
  String get btn_reconfig_hub_wifi;

  /// No description provided for @err_no_automation_perm.
  ///
  /// In en, this message translates to:
  /// **'You have not been granted automation management permission.'**
  String get err_no_automation_perm;

  /// No description provided for @err_no_device_perm_scene.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to control devices in this scene!'**
  String get err_no_device_perm_scene;

  /// No description provided for @err_no_device_to_create_scene.
  ///
  /// In en, this message translates to:
  /// **'You have no controllable devices to create a scene.'**
  String get err_no_device_to_create_scene;

  /// No description provided for @err_no_device_to_create_schedule.
  ///
  /// In en, this message translates to:
  /// **'You have no controllable devices to create a schedule.'**
  String get err_no_device_to_create_schedule;

  /// No description provided for @scene_subtitle_one_tap.
  ///
  /// In en, this message translates to:
  /// **'Smart synced scenario in just 1 tap'**
  String get scene_subtitle_one_tap;

  /// No description provided for @scene_name_example_hint.
  ///
  /// In en, this message translates to:
  /// **'E.g. Leave Home, Evening Relax...'**
  String get scene_name_example_hint;

  /// No description provided for @icon_count_label.
  ///
  /// In en, this message translates to:
  /// **'{count} Icons'**
  String icon_count_label(String count);

  /// No description provided for @selected_devices_ratio.
  ///
  /// In en, this message translates to:
  /// **'{selected}/{total} devices'**
  String selected_devices_ratio(String selected, String total);

  /// No description provided for @scene_share_hint.
  ///
  /// In en, this message translates to:
  /// **'All household members can trigger this scene'**
  String get scene_share_hint;

  /// No description provided for @scene_run_now_title.
  ///
  /// In en, this message translates to:
  /// **'Activate Scene Now'**
  String get scene_run_now_title;

  /// No description provided for @scene_run_now_desc.
  ///
  /// In en, this message translates to:
  /// **'Execute {count} device actions immediately'**
  String scene_run_now_desc(String count);

  /// No description provided for @scene_edit_desc.
  ///
  /// In en, this message translates to:
  /// **'Customize icon, color and devices'**
  String get scene_edit_desc;

  /// No description provided for @scene_delete_desc.
  ///
  /// In en, this message translates to:
  /// **'Permanently remove this scene'**
  String get scene_delete_desc;

  /// No description provided for @scene_created_by_readonly.
  ///
  /// In en, this message translates to:
  /// **'Created by {author}. You can activate it but cannot edit or delete.'**
  String scene_created_by_readonly(String author);

  /// No description provided for @scene_shared_readonly.
  ///
  /// In en, this message translates to:
  /// **'You can activate this shared scene but cannot edit or delete it.'**
  String get scene_shared_readonly;

  /// No description provided for @timer_err_gt_zero.
  ///
  /// In en, this message translates to:
  /// **'Please enter duration greater than 0'**
  String get timer_err_gt_zero;

  /// No description provided for @timer_err_max_24h.
  ///
  /// In en, this message translates to:
  /// **'Maximum duration is 24 hours (1440 minutes)'**
  String get timer_err_max_24h;

  /// No description provided for @timer_pick_devices_title.
  ///
  /// In en, this message translates to:
  /// **'Select Timer Devices'**
  String get timer_pick_devices_title;

  /// No description provided for @timer_auto_off_tag.
  ///
  /// In en, this message translates to:
  /// **'→ Auto: Timer OFF'**
  String get timer_auto_off_tag;

  /// No description provided for @timer_auto_on_tag.
  ///
  /// In en, this message translates to:
  /// **'→ Auto: Timer ON'**
  String get timer_auto_on_tag;

  /// No description provided for @btn_confirm_devices_count.
  ///
  /// In en, this message translates to:
  /// **'Confirm ({count} devices)'**
  String btn_confirm_devices_count(String count);

  /// No description provided for @timer_set_multi_success.
  ///
  /// In en, this message translates to:
  /// **'Timer set for {count} devices ({minutes} min)'**
  String timer_set_multi_success(String count, String minutes);

  /// No description provided for @err_no_cancel_timer_perm.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to cancel this timer (set by Owner or another member).'**
  String get err_no_cancel_timer_perm;

  /// No description provided for @schedule_created_by_you.
  ///
  /// In en, this message translates to:
  /// **'Created by you'**
  String get schedule_created_by_you;

  /// No description provided for @home_rules_active_count.
  ///
  /// In en, this message translates to:
  /// **'{count} rules active'**
  String home_rules_active_count(String count);

  /// No description provided for @home_rules_activated_ratio.
  ///
  /// In en, this message translates to:
  /// **'{active}/{total} active'**
  String home_rules_activated_ratio(String active, String total);

  /// No description provided for @home_name_example_hint.
  ///
  /// In en, this message translates to:
  /// **'E.g. Lakeside Condo, Villa...'**
  String get home_name_example_hint;

  /// No description provided for @badge_recommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get badge_recommended;

  /// No description provided for @home_switcher_title.
  ///
  /// In en, this message translates to:
  /// **'Manage & Switch Homes'**
  String get home_switcher_title;

  /// No description provided for @home_switcher_empty_other.
  ///
  /// In en, this message translates to:
  /// **'No other homes available'**
  String get home_switcher_empty_other;

  /// No description provided for @home_switcher_tip.
  ///
  /// In en, this message translates to:
  /// **'You can own multiple homes and switch instantly without logging out.'**
  String get home_switcher_tip;

  /// No description provided for @home_esp_unlinked_badge.
  ///
  /// In en, this message translates to:
  /// **'ESP32 not set up'**
  String get home_esp_unlinked_badge;

  /// No description provided for @home_smart_rules_count.
  ///
  /// In en, this message translates to:
  /// **'{count} smart rules'**
  String home_smart_rules_count(String count);

  /// No description provided for @home_menu_properties.
  ///
  /// In en, this message translates to:
  /// **'Properties & Rules'**
  String get home_menu_properties;

  /// No description provided for @home_menu_delete.
  ///
  /// In en, this message translates to:
  /// **'Delete this home'**
  String get home_menu_delete;

  /// No description provided for @home_switched_toast.
  ///
  /// In en, this message translates to:
  /// **'Switched to {name}!'**
  String home_switched_toast(String name);

  /// No description provided for @home_new_name_label.
  ///
  /// In en, this message translates to:
  /// **'New home name:'**
  String get home_new_name_label;

  /// No description provided for @home_new_name_hint.
  ///
  /// In en, this message translates to:
  /// **'E.g. Garden House, Apt 2, Villa...'**
  String get home_new_name_hint;

  /// No description provided for @btn_delete_forever.
  ///
  /// In en, this message translates to:
  /// **'Delete Permanently'**
  String get btn_delete_forever;

  /// No description provided for @home_icon_eco.
  ///
  /// In en, this message translates to:
  /// **'Eco Home'**
  String get home_icon_eco;

  /// No description provided for @home_icon_beach.
  ///
  /// In en, this message translates to:
  /// **'Beach House'**
  String get home_icon_beach;

  /// No description provided for @home_icon_castle.
  ///
  /// In en, this message translates to:
  /// **'Mansion'**
  String get home_icon_castle;

  /// No description provided for @home_icon_warehouse.
  ///
  /// In en, this message translates to:
  /// **'Warehouse'**
  String get home_icon_warehouse;

  /// No description provided for @home_color_zen.
  ///
  /// In en, this message translates to:
  /// **'Zen Jade'**
  String get home_color_zen;

  /// No description provided for @home_color_royal.
  ///
  /// In en, this message translates to:
  /// **'Royal Blue'**
  String get home_color_royal;

  /// No description provided for @home_color_purple.
  ///
  /// In en, this message translates to:
  /// **'Modern Purple'**
  String get home_color_purple;

  /// No description provided for @home_color_orange.
  ///
  /// In en, this message translates to:
  /// **'Energy Orange'**
  String get home_color_orange;

  /// No description provided for @home_color_emerald.
  ///
  /// In en, this message translates to:
  /// **'Emerald'**
  String get home_color_emerald;

  /// No description provided for @home_color_ruby.
  ///
  /// In en, this message translates to:
  /// **'Ruby Red'**
  String get home_color_ruby;

  /// No description provided for @home_color_amber.
  ///
  /// In en, this message translates to:
  /// **'Amber'**
  String get home_color_amber;

  /// No description provided for @home_color_slate.
  ///
  /// In en, this message translates to:
  /// **'Marble Slate'**
  String get home_color_slate;

  /// No description provided for @greeting_user.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}'**
  String greeting_user(String name);

  /// No description provided for @to_phone_label.
  ///
  /// In en, this message translates to:
  /// **'To: {phone}'**
  String to_phone_label(String phone);

  /// No description provided for @err_otp_send_title.
  ///
  /// In en, this message translates to:
  /// **'Failed to send OTP'**
  String get err_otp_send_title;

  /// No description provided for @err_link_account_title.
  ///
  /// In en, this message translates to:
  /// **'Account Linking Error'**
  String get err_link_account_title;

  /// No description provided for @err_verification_title.
  ///
  /// In en, this message translates to:
  /// **'Verification Error'**
  String get err_verification_title;

  /// No description provided for @msg_data_synced.
  ///
  /// In en, this message translates to:
  /// **'Data synced!'**
  String get msg_data_synced;

  /// No description provided for @google_sign_in_label.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google'**
  String get google_sign_in_label;

  /// No description provided for @member_perm_dialog_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Device control permissions'**
  String get member_perm_dialog_subtitle;

  /// No description provided for @member_all_devices.
  ///
  /// In en, this message translates to:
  /// **'Full Access (All devices)'**
  String get member_all_devices;

  /// No description provided for @member_selected_devices_only.
  ///
  /// In en, this message translates to:
  /// **'Selected devices only'**
  String get member_selected_devices_only;

  /// No description provided for @member_select_devices_count.
  ///
  /// In en, this message translates to:
  /// **'Select devices to control ({selected}/{total})'**
  String member_select_devices_count(String selected, String total);

  /// No description provided for @msg_device_perms_updated.
  ///
  /// In en, this message translates to:
  /// **'Device permissions updated'**
  String get msg_device_perms_updated;

  /// No description provided for @err_update_failed.
  ///
  /// In en, this message translates to:
  /// **'Update failed'**
  String get err_update_failed;

  /// No description provided for @sent_invites_header.
  ///
  /// In en, this message translates to:
  /// **'Sent Invitations ({count}):'**
  String sent_invites_header(String count);

  /// No description provided for @err_invalid_username_input.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid Username'**
  String get err_invalid_username_input;

  /// No description provided for @msg_invite_sent_to.
  ///
  /// In en, this message translates to:
  /// **'Invitation sent to {username}'**
  String msg_invite_sent_to(String username);

  /// No description provided for @msg_invite_revoked.
  ///
  /// In en, this message translates to:
  /// **'Revoked invitation to {username}'**
  String msg_invite_revoked(String username);

  /// No description provided for @msg_invite_declined.
  ///
  /// In en, this message translates to:
  /// **'Declined invitation from {username}'**
  String msg_invite_declined(String username);

  /// No description provided for @msg_member_removed.
  ///
  /// In en, this message translates to:
  /// **'Removed access for {username}'**
  String msg_member_removed(String username);

  /// No description provided for @msg_member_perms_updated_for.
  ///
  /// In en, this message translates to:
  /// **'Updated device permissions for {username}'**
  String msg_member_perms_updated_for(String username);

  /// No description provided for @msg_member_disabled_user.
  ///
  /// In en, this message translates to:
  /// **'Disabled {username}'**
  String msg_member_disabled_user(String username);

  /// No description provided for @msg_member_enabled_user.
  ///
  /// In en, this message translates to:
  /// **'Restored {username}'**
  String msg_member_enabled_user(String username);

  /// No description provided for @msg_auto_granted_user.
  ///
  /// In en, this message translates to:
  /// **'Granted automation edit to {username}'**
  String msg_auto_granted_user(String username);

  /// No description provided for @msg_auto_revoked_user.
  ///
  /// In en, this message translates to:
  /// **'Revoked automation edit from {username}'**
  String msg_auto_revoked_user(String username);

  /// No description provided for @msg_role_updated_user.
  ///
  /// In en, this message translates to:
  /// **'Updated role for {username}'**
  String msg_role_updated_user(String username);

  /// No description provided for @settings_hub_linked_mac.
  ///
  /// In en, this message translates to:
  /// **'Linked (MAC: {mac})'**
  String settings_hub_linked_mac(String mac);

  /// No description provided for @settings_hub_linked_desc.
  ///
  /// In en, this message translates to:
  /// **'Configure Wi-Fi network and Hub link'**
  String get settings_hub_linked_desc;

  /// No description provided for @settings_hub_linked_prompt.
  ///
  /// In en, this message translates to:
  /// **'Your Hub is securely linked. Do you want to reconfigure Wi-Fi or unlink & Factory Reset the Hub remotely?'**
  String get settings_hub_linked_prompt;

  /// No description provided for @settings_hub_offline_unlink_title.
  ///
  /// In en, this message translates to:
  /// **'ESP32 Hub is offline!'**
  String get settings_hub_offline_unlink_title;

  /// No description provided for @settings_hub_offline_unlink_desc.
  ///
  /// In en, this message translates to:
  /// **'If the device is lost or damaged, unlinking removes it from your cloud account while the board retains old config until manually reset.'**
  String get settings_hub_offline_unlink_desc;

  /// No description provided for @btn_unlink_anyway_offline.
  ///
  /// In en, this message translates to:
  /// **'Unlink Anyway (Hub offline)'**
  String get btn_unlink_anyway_offline;

  /// No description provided for @btn_check_again_short.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get btn_check_again_short;

  /// No description provided for @admin_pass_hub_title.
  ///
  /// In en, this message translates to:
  /// **'Hub Admin Password'**
  String get admin_pass_hub_title;

  /// No description provided for @admin_pass_unlink_desc.
  ///
  /// In en, this message translates to:
  /// **'Please enter ESP32 Hub admin password to authorize remote unlink & wipe.'**
  String get admin_pass_unlink_desc;

  /// No description provided for @admin_pass_reconfig_desc.
  ///
  /// In en, this message translates to:
  /// **'Please enter ESP32 Hub admin password to change Wi-Fi & MQTT settings.'**
  String get admin_pass_reconfig_desc;

  /// No description provided for @admin_pass_ota_desc.
  ///
  /// In en, this message translates to:
  /// **'Please enter ESP32 Hub admin password to authorize firmware upgrade.'**
  String get admin_pass_ota_desc;

  /// No description provided for @security_action_canceled.
  ///
  /// In en, this message translates to:
  /// **'Security Action Canceled'**
  String get security_action_canceled;

  /// No description provided for @security_admin_pass_missing_unlink.
  ///
  /// In en, this message translates to:
  /// **'Admin password not verified. ESP32 Hub remains protected.'**
  String get security_admin_pass_missing_unlink;

  /// No description provided for @security_identity_missing_unlink.
  ///
  /// In en, this message translates to:
  /// **'Identity verification incomplete. ESP32 Hub remains intact.'**
  String get security_identity_missing_unlink;

  /// No description provided for @security_admin_pass_missing_reconfig.
  ///
  /// In en, this message translates to:
  /// **'Admin password not verified. ESP32 Hub config kept safe.'**
  String get security_admin_pass_missing_reconfig;

  /// No description provided for @security_identity_missing_ota.
  ///
  /// In en, this message translates to:
  /// **'Identity not verified. Firmware upgrade safely canceled.'**
  String get security_identity_missing_ota;

  /// No description provided for @security_admin_pass_missing_ota.
  ///
  /// In en, this message translates to:
  /// **'Admin password not verified. ESP32 Hub stays on current version.'**
  String get security_admin_pass_missing_ota;

  /// No description provided for @reason_unlink_hub.
  ///
  /// In en, this message translates to:
  /// **'confirm unlinking and remotely wiping ESP32 Hub configuration'**
  String get reason_unlink_hub;

  /// No description provided for @reason_ota_hub.
  ///
  /// In en, this message translates to:
  /// **'confirm ESP32 Hub firmware upgrade'**
  String get reason_ota_hub;

  /// No description provided for @unlink_hub_final_mac_note.
  ///
  /// In en, this message translates to:
  /// **'Hub MAC: {mac} • ESP32 will immediately wipe /config.json, turn off all relays, and reboot into AP Setup.'**
  String unlink_hub_final_mac_note(String mac);

  /// No description provided for @btn_reset_and_unlink.
  ///
  /// In en, this message translates to:
  /// **'Send Reset & Unlink'**
  String get btn_reset_and_unlink;

  /// No description provided for @btn_keep_linked.
  ///
  /// In en, this message translates to:
  /// **'Keep Linked'**
  String get btn_keep_linked;

  /// No description provided for @unlink_hub_cloud_success.
  ///
  /// In en, this message translates to:
  /// **'Successfully unlinked ESP32 Hub from your Cloud account.'**
  String get unlink_hub_cloud_success;

  /// No description provided for @detail_action_label.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get detail_action_label;

  /// No description provided for @detail_mac_label.
  ///
  /// In en, this message translates to:
  /// **'MAC Address'**
  String get detail_mac_label;

  /// No description provided for @detail_esp_signal_label.
  ///
  /// In en, this message translates to:
  /// **'ESP32 Signal'**
  String get detail_esp_signal_label;

  /// No description provided for @detail_time_label.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get detail_time_label;

  /// No description provided for @detail_reset_sent.
  ///
  /// In en, this message translates to:
  /// **'Secure Reset command sent'**
  String get detail_reset_sent;

  /// No description provided for @detail_hub_offline_removed.
  ///
  /// In en, this message translates to:
  /// **'Hub Offline (Removed from Cloud)'**
  String get detail_hub_offline_removed;

  /// No description provided for @detail_factory_reset_unlink.
  ///
  /// In en, this message translates to:
  /// **'Factory Reset & Unlink Hub'**
  String get detail_factory_reset_unlink;

  /// No description provided for @hub_unlinked_short.
  ///
  /// In en, this message translates to:
  /// **'Hub Not Linked'**
  String get hub_unlinked_short;

  /// No description provided for @hub_unlinked_setup_desc.
  ///
  /// In en, this message translates to:
  /// **'No ESP32 Hub is linked to this account. Please set up Hub Wi-Fi first.'**
  String get hub_unlinked_setup_desc;

  /// No description provided for @hub_offline_title.
  ///
  /// In en, this message translates to:
  /// **'ESP32 Hub Offline'**
  String get hub_offline_title;

  /// No description provided for @hub_offline_troubleshoot.
  ///
  /// In en, this message translates to:
  /// **'Please check device power supply and Wi-Fi connection.'**
  String get hub_offline_troubleshoot;

  /// No description provided for @label_hub_id.
  ///
  /// In en, this message translates to:
  /// **'Hub ID'**
  String get label_hub_id;

  /// No description provided for @label_status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get label_status;

  /// No description provided for @label_troubleshoot.
  ///
  /// In en, this message translates to:
  /// **'Troubleshoot'**
  String get label_troubleshoot;

  /// No description provided for @restart_hub_tls_note.
  ///
  /// In en, this message translates to:
  /// **'MAC: {mac} • Command sent over encrypted MQTT TLS.'**
  String restart_hub_tls_note(String mac);

  /// No description provided for @btn_restart_now.
  ///
  /// In en, this message translates to:
  /// **'Restart Now'**
  String get btn_restart_now;

  /// No description provided for @detail_remote_reboot.
  ///
  /// In en, this message translates to:
  /// **'Remote Hub Reboot'**
  String get detail_remote_reboot;

  /// No description provided for @detail_device_mac.
  ///
  /// In en, this message translates to:
  /// **'Device MAC'**
  String get detail_device_mac;

  /// No description provided for @detail_control_channel.
  ///
  /// In en, this message translates to:
  /// **'Control Channel'**
  String get detail_control_channel;

  /// No description provided for @detail_tls_channel.
  ///
  /// In en, this message translates to:
  /// **'Encrypted TLS Channel'**
  String get detail_tls_channel;

  /// No description provided for @err_send_cmd_title.
  ///
  /// In en, this message translates to:
  /// **'Command Failed'**
  String get err_send_cmd_title;

  /// No description provided for @err_send_reboot_failed.
  ///
  /// In en, this message translates to:
  /// **'Could not send reboot command: {err}'**
  String err_send_reboot_failed(String err);

  /// No description provided for @delete_sub_home_confirm_desc.
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone. The app will automatically switch back to your primary home.'**
  String get delete_sub_home_confirm_desc;

  /// No description provided for @msg_deleted_sub_home.
  ///
  /// In en, this message translates to:
  /// **'Deleted home and returned to primary home!'**
  String get msg_deleted_sub_home;

  /// No description provided for @delete_sub_home_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete {name} and return to primary home'**
  String delete_sub_home_subtitle(String name);

  /// No description provided for @hub_reconfig_title.
  ///
  /// In en, this message translates to:
  /// **'Reconfigure Hub'**
  String get hub_reconfig_title;

  /// No description provided for @hub_reconfig_online.
  ///
  /// In en, this message translates to:
  /// **'Hub online'**
  String get hub_reconfig_online;

  /// No description provided for @hub_reconfig_offline.
  ///
  /// In en, this message translates to:
  /// **'Hub offline'**
  String get hub_reconfig_offline;

  /// No description provided for @hub_reconfig_online_desc.
  ///
  /// In en, this message translates to:
  /// **'New Wi-Fi and MQTT settings can be sent directly to the Hub.'**
  String get hub_reconfig_online_desc;

  /// No description provided for @hub_reconfig_offline_desc.
  ///
  /// In en, this message translates to:
  /// **'Save the settings to the server or connect directly to the Hub’s Wi-Fi access point.'**
  String get hub_reconfig_offline_desc;

  /// No description provided for @hub_wifi_section.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi network'**
  String get hub_wifi_section;

  /// No description provided for @hub_wifi_ssid_label.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi Name (SSID)'**
  String get hub_wifi_ssid_label;

  /// No description provided for @hub_wifi_ssid_hint.
  ///
  /// In en, this message translates to:
  /// **'Enter the 2.4 GHz network name'**
  String get hub_wifi_ssid_hint;

  /// No description provided for @hub_scan_wifi_tooltip.
  ///
  /// In en, this message translates to:
  /// **'Scan nearby Wi-Fi'**
  String get hub_scan_wifi_tooltip;

  /// No description provided for @hub_no_wifi_found.
  ///
  /// In en, this message translates to:
  /// **'No available Wi-Fi networks found'**
  String get hub_no_wifi_found;

  /// No description provided for @hub_err_empty_ssid.
  ///
  /// In en, this message translates to:
  /// **'Please enter or select a Wi-Fi Name (SSID)'**
  String get hub_err_empty_ssid;

  /// No description provided for @hub_mqtt_section.
  ///
  /// In en, this message translates to:
  /// **'MQTT connection'**
  String get hub_mqtt_section;

  /// No description provided for @hub_mqtt_host_label.
  ///
  /// In en, this message translates to:
  /// **'MQTT host'**
  String get hub_mqtt_host_label;

  /// No description provided for @hub_err_empty_mqtt.
  ///
  /// In en, this message translates to:
  /// **'Please enter MQTT server address'**
  String get hub_err_empty_mqtt;

  /// No description provided for @hub_comm_channel_title.
  ///
  /// In en, this message translates to:
  /// **'Control channel'**
  String get hub_comm_channel_title;

  /// No description provided for @hub_comm_channel_desc.
  ///
  /// In en, this message translates to:
  /// **'The channel uses your home ID and the Hub’s MAC address.'**
  String get hub_comm_channel_desc;

  /// No description provided for @hub_admin_security_section.
  ///
  /// In en, this message translates to:
  /// **'Administrator access'**
  String get hub_admin_security_section;

  /// No description provided for @hub_admin_pass_desc.
  ///
  /// In en, this message translates to:
  /// **'This password is required to change Wi-Fi settings, map pins or unlink the Hub.'**
  String get hub_admin_pass_desc;

  /// No description provided for @hub_err_empty_admin_pass.
  ///
  /// In en, this message translates to:
  /// **'Admin password cannot be empty'**
  String get hub_err_empty_admin_pass;

  /// No description provided for @hub_btn_apply_ota.
  ///
  /// In en, this message translates to:
  /// **'Send settings to Hub'**
  String get hub_btn_apply_ota;

  /// No description provided for @hub_btn_save_cloud.
  ///
  /// In en, this message translates to:
  /// **'Save to server'**
  String get hub_btn_save_cloud;

  /// No description provided for @hub_btn_softap.
  ///
  /// In en, this message translates to:
  /// **'Connect directly to Hub Wi-Fi'**
  String get hub_btn_softap;

  /// No description provided for @hub_reconfig_confirm_title.
  ///
  /// In en, this message translates to:
  /// **'Confirm Wi-Fi & MQTT Change'**
  String get hub_reconfig_confirm_title;

  /// No description provided for @hub_reconfig_confirm_desc.
  ///
  /// In en, this message translates to:
  /// **'ESP32 Hub will save the new configuration and reboot to join the new Wi-Fi and MQTT Broker.'**
  String get hub_reconfig_confirm_desc;

  /// No description provided for @hub_reconfig_summary.
  ///
  /// In en, this message translates to:
  /// **'New Wi-Fi: {ssid}\nMQTT Broker: {broker}\nHub MAC: {mac}'**
  String hub_reconfig_summary(String ssid, String broker, String mac);

  /// No description provided for @hub_btn_push_ota_now.
  ///
  /// In en, this message translates to:
  /// **'Send settings'**
  String get hub_btn_push_ota_now;

  /// No description provided for @btn_review.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get btn_review;

  /// No description provided for @hub_reconfig_success_title.
  ///
  /// In en, this message translates to:
  /// **'Configuration Updated'**
  String get hub_reconfig_success_title;

  /// No description provided for @hub_reconfig_ota_success_desc.
  ///
  /// In en, this message translates to:
  /// **'Pushed new Wi-Fi & MQTT config to ESP32 Hub via OTA! The board is rebooting into the new network.'**
  String get hub_reconfig_ota_success_desc;

  /// No description provided for @hub_reconfig_cloud_success_desc.
  ///
  /// In en, this message translates to:
  /// **'Saved new configuration to Cloud. Since Hub is offline, provision via AP or wait for Hub reconnect.'**
  String get hub_reconfig_cloud_success_desc;

  /// No description provided for @btn_done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get btn_done;

  /// No description provided for @hub_reconfig_err_title.
  ///
  /// In en, this message translates to:
  /// **'Failed to Apply Config'**
  String get hub_reconfig_err_title;

  /// No description provided for @hub_reconfig_err_desc.
  ///
  /// In en, this message translates to:
  /// **'Unable to update configuration'**
  String get hub_reconfig_err_desc;

  /// No description provided for @hub_reconfig_method_cloud.
  ///
  /// In en, this message translates to:
  /// **'Saved to Cloud (Hub Offline)'**
  String get hub_reconfig_method_cloud;

  /// No description provided for @hub_reconfig_method_ota.
  ///
  /// In en, this message translates to:
  /// **'Cloud OTA Command (Success)'**
  String get hub_reconfig_method_ota;

  /// No description provided for @hub_reconfig_method_local.
  ///
  /// In en, this message translates to:
  /// **'Direct LAN/BLE Zero-Touch (Success)'**
  String get hub_reconfig_method_local;

  /// No description provided for @detail_new_wifi.
  ///
  /// In en, this message translates to:
  /// **'New Wi-Fi'**
  String get detail_new_wifi;

  /// No description provided for @detail_method.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get detail_method;

  /// No description provided for @err_wifi_scan_failed.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi scan error: {err}'**
  String err_wifi_scan_failed(String err);

  /// No description provided for @wifi_band_24_available.
  ///
  /// In en, this message translates to:
  /// **'Supported band: 2.4GHz ({count} networks available)'**
  String wifi_band_24_available(String count);

  /// No description provided for @wifi_no_internet_prompt.
  ///
  /// In en, this message translates to:
  /// **'Network has no Internet, continue?'**
  String get wifi_no_internet_prompt;

  /// No description provided for @wifi_hub_not_connected_title.
  ///
  /// In en, this message translates to:
  /// **'Not Connected to ESP32 Hub'**
  String get wifi_hub_not_connected_title;

  /// No description provided for @wifi_hub_not_connected_desc.
  ///
  /// In en, this message translates to:
  /// **'Join the Hub’s Wi-Fi on your phone to continue setup.'**
  String get wifi_hub_not_connected_desc;

  /// No description provided for @wifi_troubleshoot_checklist.
  ///
  /// In en, this message translates to:
  /// **'Check ESP32 Board:\n• Ensure ESP32 is powered on (red LED lit).\n• Blue LED (GPIO 2) blinks rapidly (AP setup mode).\n• If solid or off: Hold BOOT button for 5s to reset.\n• Ensure Phone Location (GPS) and Wi-Fi are enabled.'**
  String get wifi_troubleshoot_checklist;

  /// No description provided for @wifi_connected_continue.
  ///
  /// In en, this message translates to:
  /// **'Connected ({mac}) • Continue'**
  String wifi_connected_continue(String mac);

  /// No description provided for @wifi_check_hub_continue.
  ///
  /// In en, this message translates to:
  /// **'Check and continue'**
  String get wifi_check_hub_continue;

  /// No description provided for @wifi_setting_up_for.
  ///
  /// In en, this message translates to:
  /// **'Setting up for: '**
  String get wifi_setting_up_for;

  /// No description provided for @wifi_exclusive_hub_note.
  ///
  /// In en, this message translates to:
  /// **'{type} • ESP32 Hub will link exclusively to this home'**
  String wifi_exclusive_hub_note(String type);

  /// No description provided for @wifi_wizard_checking.
  ///
  /// In en, this message translates to:
  /// **'Check the Hub connection'**
  String get wifi_wizard_checking;

  /// No description provided for @wifi_wizard_handshaking.
  ///
  /// In en, this message translates to:
  /// **'Verify the Hub'**
  String get wifi_wizard_handshaking;

  /// No description provided for @wifi_wizard_not_found.
  ///
  /// In en, this message translates to:
  /// **'ESP32 device not found (192.168.4.1). Please connect to Hub Wi-Fi.'**
  String get wifi_wizard_not_found;

  /// No description provided for @wifi_wizard_sending_cfg.
  ///
  /// In en, this message translates to:
  /// **'Send Wi-Fi and MQTT settings'**
  String get wifi_wizard_sending_cfg;

  /// No description provided for @wifi_wizard_rejected.
  ///
  /// In en, this message translates to:
  /// **'The Hub rejected the settings. Check the admin password, then try again.'**
  String get wifi_wizard_rejected;

  /// No description provided for @wifi_wizard_waiting_cloud.
  ///
  /// In en, this message translates to:
  /// **'Wait for the Hub to connect to the server'**
  String get wifi_wizard_waiting_cloud;

  /// No description provided for @wifi_wizard_signal_ack.
  ///
  /// In en, this message translates to:
  /// **'Confirm activation'**
  String get wifi_wizard_signal_ack;

  /// No description provided for @wifi_wizard_waiting_loop.
  ///
  /// In en, this message translates to:
  /// **'Waiting for initial Hub signal ({sec}s / 3 min)...'**
  String wifi_wizard_waiting_loop(String sec);

  /// No description provided for @wifi_wizard_completed_nav.
  ///
  /// In en, this message translates to:
  /// **'Setup complete! Features unlocked. Opening Device Mapping...'**
  String get wifi_wizard_completed_nav;

  /// No description provided for @ota_denied_title.
  ///
  /// In en, this message translates to:
  /// **'Access Denied'**
  String get ota_denied_title;

  /// No description provided for @ota_owner_only_desc.
  ///
  /// In en, this message translates to:
  /// **'Only the home owner can update the Hub firmware.'**
  String get ota_owner_only_desc;

  /// No description provided for @ota_offline_desc.
  ///
  /// In en, this message translates to:
  /// **'ESP32 Hub is offline (power or Wi-Fi lost). Please check device before upgrading firmware.'**
  String get ota_offline_desc;

  /// No description provided for @ota_require_online.
  ///
  /// In en, this message translates to:
  /// **'Hub must be online to receive OTA command'**
  String get ota_require_online;

  /// No description provided for @ota_no_update_title.
  ///
  /// In en, this message translates to:
  /// **'No New Firmware'**
  String get ota_no_update_title;

  /// No description provided for @ota_no_update_desc.
  ///
  /// In en, this message translates to:
  /// **'No firmware binary (.bin) is currently ready on server for ESP32 Hub OTA.'**
  String get ota_no_update_desc;

  /// No description provided for @ota_server_label.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get ota_server_label;

  /// No description provided for @ota_binary_not_found.
  ///
  /// In en, this message translates to:
  /// **'firmware.bin not found'**
  String get ota_binary_not_found;

  /// No description provided for @ota_up_to_date_title.
  ///
  /// In en, this message translates to:
  /// **'No newer version available'**
  String get ota_up_to_date_title;

  /// No description provided for @ota_up_to_date_desc.
  ///
  /// In en, this message translates to:
  /// **'Compare the installed version with the server package before reinstalling.'**
  String get ota_up_to_date_desc;

  /// No description provided for @ota_hub_version_label.
  ///
  /// In en, this message translates to:
  /// **'Hub Version'**
  String get ota_hub_version_label;

  /// No description provided for @ota_latest_server_label.
  ///
  /// In en, this message translates to:
  /// **'Latest on Server'**
  String get ota_latest_server_label;

  /// No description provided for @ota_optimal_status.
  ///
  /// In en, this message translates to:
  /// **'Running optimally'**
  String get ota_optimal_status;

  /// No description provided for @ota_reflash_hint.
  ///
  /// In en, this message translates to:
  /// **'Continue only if you need to reinstall the Hub firmware.'**
  String get ota_reflash_hint;

  /// No description provided for @ota_btn_reflash.
  ///
  /// In en, this message translates to:
  /// **'Reinstall firmware'**
  String get ota_btn_reflash;

  /// No description provided for @ota_new_found_desc.
  ///
  /// In en, this message translates to:
  /// **'New firmware version is ready to flash to ESP32 Hub.'**
  String get ota_new_found_desc;

  /// No description provided for @ota_new_version_label.
  ///
  /// In en, this message translates to:
  /// **'New Version'**
  String get ota_new_version_label;

  /// No description provided for @ota_size_label.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get ota_size_label;

  /// No description provided for @ota_security_verify_label.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get ota_security_verify_label;

  /// No description provided for @ota_ecdsa_signed.
  ///
  /// In en, this message translates to:
  /// **'ECDSA Digital Signature (Verified)'**
  String get ota_ecdsa_signed;

  /// No description provided for @ota_target_label.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get ota_target_label;

  /// No description provided for @ota_flash_caution.
  ///
  /// In en, this message translates to:
  /// **'Keep the Hub powered and connected to Wi-Fi throughout the update.'**
  String get ota_flash_caution;

  /// No description provided for @ota_sending_cmd.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the Hub to acknowledge the update.'**
  String get ota_sending_cmd;

  /// No description provided for @ota_flashing_progress.
  ///
  /// In en, this message translates to:
  /// **'The Hub reports {progress}% complete.'**
  String ota_flashing_progress(String progress);

  /// No description provided for @ota_flash_rebooting.
  ///
  /// In en, this message translates to:
  /// **'The Hub confirmed the update and is restarting.'**
  String get ota_flash_rebooting;

  /// No description provided for @ota_flash_error.
  ///
  /// In en, this message translates to:
  /// **'Error during firmware flash!'**
  String get ota_flash_error;

  /// No description provided for @ota_flash_back_online.
  ///
  /// In en, this message translates to:
  /// **'The Hub has reconnected. Check the version in Release history.'**
  String get ota_flash_back_online;

  /// No description provided for @ota_timeout_90s.
  ///
  /// In en, this message translates to:
  /// **'No response after 90 seconds. Check the Hub status before retrying.'**
  String get ota_timeout_90s;

  /// No description provided for @ota_server_accepted.
  ///
  /// In en, this message translates to:
  /// **'The server accepted the request. Waiting for the Hub.'**
  String get ota_server_accepted;

  /// No description provided for @ota_status_success_title.
  ///
  /// In en, this message translates to:
  /// **'Update complete'**
  String get ota_status_success_title;

  /// No description provided for @ota_status_failed_title.
  ///
  /// In en, this message translates to:
  /// **'Could not complete the update'**
  String get ota_status_failed_title;

  /// No description provided for @ota_status_flashing_title.
  ///
  /// In en, this message translates to:
  /// **'Updating Hub'**
  String get ota_status_flashing_title;

  /// No description provided for @ota_badge_done.
  ///
  /// In en, this message translates to:
  /// **'DONE'**
  String get ota_badge_done;

  /// No description provided for @ota_badge_error.
  ///
  /// In en, this message translates to:
  /// **'ERROR'**
  String get ota_badge_error;

  /// No description provided for @ota_badge_flashing.
  ///
  /// In en, this message translates to:
  /// **'FLASHING'**
  String get ota_badge_flashing;

  /// No description provided for @ota_keep_power_wifi.
  ///
  /// In en, this message translates to:
  /// **'Keep power & Wi-Fi stable throughout flashing'**
  String get ota_keep_power_wifi;

  /// No description provided for @ota_verified_100.
  ///
  /// In en, this message translates to:
  /// **'100% Firmware flashed & integrity verified!'**
  String get ota_verified_100;

  /// No description provided for @ota_swap_boot_note.
  ///
  /// In en, this message translates to:
  /// **'ESP32 Hub is swapping boot partitions and rebooting (~5–10s).'**
  String get ota_swap_boot_note;

  /// No description provided for @ota_unknown_error.
  ///
  /// In en, this message translates to:
  /// **'An unknown error occurred.'**
  String get ota_unknown_error;

  /// No description provided for @changelog_version_build.
  ///
  /// In en, this message translates to:
  /// **'Version {version} • Build {build}'**
  String changelog_version_build(String version, String build);

  /// No description provided for @changelog_cloud_server_ver.
  ///
  /// In en, this message translates to:
  /// **'Cloud Server: v{version} (Build {build})'**
  String changelog_cloud_server_ver(String version, String build);

  /// No description provided for @changelog_cdn_channel.
  ///
  /// In en, this message translates to:
  /// **'Official ZenHome Cloud CDN Channel'**
  String get changelog_cdn_channel;

  /// No description provided for @changelog_esp_hw_title.
  ///
  /// In en, this message translates to:
  /// **'ESP32 Hub Microcontroller'**
  String get changelog_esp_hw_title;

  /// No description provided for @changelog_esp_hw_arch.
  ///
  /// In en, this message translates to:
  /// **'Dual-Partition OTA Architecture • ECDSA Signed'**
  String get changelog_esp_hw_arch;

  /// No description provided for @changelog_feat1_title.
  ///
  /// In en, this message translates to:
  /// **'Soft Luxury Glass Architecture'**
  String get changelog_feat1_title;

  /// No description provided for @changelog_feat1_desc.
  ///
  /// In en, this message translates to:
  /// **'Refined translucent aurora optics, hairline rims, and unified 6 Zen Luxury presets.'**
  String get changelog_feat1_desc;

  /// No description provided for @changelog_feat2_title.
  ///
  /// In en, this message translates to:
  /// **'Dynamic Bilingual Localization'**
  String get changelog_feat2_title;

  /// No description provided for @changelog_feat2_desc.
  ///
  /// In en, this message translates to:
  /// **'Full bilingual English & Vietnamese support across every screen and dialog.'**
  String get changelog_feat2_desc;

  /// No description provided for @changelog_feat3_title.
  ///
  /// In en, this message translates to:
  /// **'Cloud Security & Firestore RBAC'**
  String get changelog_feat3_title;

  /// No description provided for @changelog_feat3_desc.
  ///
  /// In en, this message translates to:
  /// **'Hardened Firestore security rules and seamless multi-identity account matching.'**
  String get changelog_feat3_desc;

  /// No description provided for @changelog_feat4_title.
  ///
  /// In en, this message translates to:
  /// **'Network & Offline Resilience'**
  String get changelog_feat4_title;

  /// No description provided for @changelog_feat4_desc.
  ///
  /// In en, this message translates to:
  /// **'Eliminated UDP broadcast crashes on Android 14–16 and hardened MQTT reconnection.'**
  String get changelog_feat4_desc;

  /// No description provided for @changelog_feat5_title.
  ///
  /// In en, this message translates to:
  /// **'120Hz Performance & Fast Startup'**
  String get changelog_feat5_title;

  /// No description provided for @changelog_feat5_desc.
  ///
  /// In en, this message translates to:
  /// **'Accelerated cloud sync and reduced background network & GPU overhead.'**
  String get changelog_feat5_desc;

  /// No description provided for @changelog_rel_1_8_21.
  ///
  /// In en, this message translates to:
  /// **'Soft translucent Liquid Glass upgrade, hairline rims, Hybrid Glass 120Hz cards, and overflow fixes across all screens.'**
  String get changelog_rel_1_8_21;

  /// No description provided for @changelog_rel_1_8_20.
  ///
  /// In en, this message translates to:
  /// **'Introduced Anti-Collision Semantic Palette for 6 Zen Luxury presets and 120fps tab/menu smoothness.'**
  String get changelog_rel_1_8_20;

  /// No description provided for @changelog_rel_1_8_19.
  ///
  /// In en, this message translates to:
  /// **'Zen Liquid Glass 2.0 aurora backdrop, beveled rims, and unified glass dialogs across screens.'**
  String get changelog_rel_1_8_19;

  /// No description provided for @changelog_rel_1_8_18.
  ///
  /// In en, this message translates to:
  /// **'Resolved 9/9 Cloudflare Audit security items: tightened Firestore rules, blocked IDOR, enforced ECDSA P-256 OTA signatures.'**
  String get changelog_rel_1_8_18;

  /// No description provided for @changelog_rel_1_8_17.
  ///
  /// In en, this message translates to:
  /// **'Launched Zen Liquid Glass UI generation for weather, device cards, and floating navigation.'**
  String get changelog_rel_1_8_17;

  /// No description provided for @changelog_rel_1_8_1.
  ///
  /// In en, this message translates to:
  /// **'Added smooth spring UI animations, Root protection, tightened Local LAN API and power-loss state sync.'**
  String get changelog_rel_1_8_1;

  /// No description provided for @changelog_rel_1_8_0.
  ///
  /// In en, this message translates to:
  /// **'Added Admin Passkey authentication, release changelog viewer, and dynamic language switching.'**
  String get changelog_rel_1_8_0;

  /// No description provided for @changelog_rel_1_7_14.
  ///
  /// In en, this message translates to:
  /// **'Fixed UDP Socket broadcast issues on Android 16 and guarded stream listeners.'**
  String get changelog_rel_1_7_14;

  /// No description provided for @changelog_rel_1_7_13.
  ///
  /// In en, this message translates to:
  /// **'Optimized multi-session auth flow and high-security real-time sync.'**
  String get changelog_rel_1_7_13;

  /// No description provided for @changelog_rel_1_7_10.
  ///
  /// In en, this message translates to:
  /// **'Integrated bidirectional Firebase Crashlytics sync and web monitoring.'**
  String get changelog_rel_1_7_10;

  /// No description provided for @changelog_rel_1_7_0.
  ///
  /// In en, this message translates to:
  /// **'Launched ZenHome Fluent Design UI with Dark Mode and sensor cards.'**
  String get changelog_rel_1_7_0;

  /// No description provided for @mapping_gpio_conflict_detail.
  ///
  /// In en, this message translates to:
  /// **'GPIO pin {pin} is already assigned to multiple devices: \"{names}\". Each device needs a unique GPIO pin.'**
  String mapping_gpio_conflict_detail(String pin, String names);

  /// No description provided for @mapping_room_conflict_detail.
  ///
  /// In en, this message translates to:
  /// **'\"{room}\" has multiple devices named \"{name}\". Please use unique names.'**
  String mapping_room_conflict_detail(String room, String name);

  /// No description provided for @mapping_gpio_in_use_detail.
  ///
  /// In en, this message translates to:
  /// **'GPIO pin {pin} is already used by \"{name}\" ({room}). Please pick another pin!'**
  String mapping_gpio_in_use_detail(String pin, String name, String room);

  /// No description provided for @mapping_room_name_exists_detail.
  ///
  /// In en, this message translates to:
  /// **'\"{room}\" already has a device named \"{name}\". Please choose a different name!'**
  String mapping_room_name_exists_detail(String room, String name);

  /// No description provided for @mapping_dup_id_detail.
  ///
  /// In en, this message translates to:
  /// **'Device ID \"{id}\" is already used by another device. Please choose a different ID.'**
  String mapping_dup_id_detail(String id);

  /// No description provided for @mapping_delete_warning_detail.
  ///
  /// In en, this message translates to:
  /// **'Room: {room} • ID: {id}\nNote: Any schedules, timers, and scenes linked to this device will be removed.'**
  String mapping_delete_warning_detail(String room, String id);

  /// No description provided for @detail_gpio_pin.
  ///
  /// In en, this message translates to:
  /// **'GPIO Pin'**
  String get detail_gpio_pin;

  /// No description provided for @detail_duplicate_devices.
  ///
  /// In en, this message translates to:
  /// **'Duplicate Devices'**
  String get detail_duplicate_devices;

  /// No description provided for @detail_requirement.
  ///
  /// In en, this message translates to:
  /// **'Requirement'**
  String get detail_requirement;

  /// No description provided for @mapping_req_change_gpio.
  ///
  /// In en, this message translates to:
  /// **'Change GPIO pin before saving'**
  String get mapping_req_change_gpio;

  /// No description provided for @mapping_req_rename_device.
  ///
  /// In en, this message translates to:
  /// **'Rename device before saving'**
  String get mapping_req_rename_device;

  /// No description provided for @detail_area.
  ///
  /// In en, this message translates to:
  /// **'Room / Area'**
  String get detail_area;

  /// No description provided for @detail_conflict_name.
  ///
  /// In en, this message translates to:
  /// **'Conflicting Name'**
  String get detail_conflict_name;

  /// No description provided for @detail_entered_id.
  ///
  /// In en, this message translates to:
  /// **'Entered ID'**
  String get detail_entered_id;

  /// No description provided for @detail_used_by.
  ///
  /// In en, this message translates to:
  /// **'Used by'**
  String get detail_used_by;

  /// No description provided for @detail_room.
  ///
  /// In en, this message translates to:
  /// **'Room'**
  String get detail_room;

  /// No description provided for @detail_dup_name.
  ///
  /// In en, this message translates to:
  /// **'Duplicate Name'**
  String get detail_dup_name;

  /// No description provided for @detail_mode.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get detail_mode;

  /// No description provided for @mapping_saved_offline_mode.
  ///
  /// In en, this message translates to:
  /// **'Saved locally (Offline)'**
  String get mapping_saved_offline_mode;

  /// No description provided for @detail_details_prefix.
  ///
  /// In en, this message translates to:
  /// **'Details: {details}'**
  String detail_details_prefix(String details);

  /// No description provided for @mapping_device_count.
  ///
  /// In en, this message translates to:
  /// **'Device Count'**
  String get mapping_device_count;

  /// No description provided for @mapping_cloud_sync.
  ///
  /// In en, this message translates to:
  /// **'Cloud Sync'**
  String get mapping_cloud_sync;

  /// No description provided for @mapping_firestore_ok.
  ///
  /// In en, this message translates to:
  /// **'Firestore succeeded'**
  String get mapping_firestore_ok;

  /// No description provided for @mapping_esp_sync.
  ///
  /// In en, this message translates to:
  /// **'ESP32 Sync'**
  String get mapping_esp_sync;

  /// No description provided for @mapping_sent_secure.
  ///
  /// In en, this message translates to:
  /// **'Sent via encrypted channel'**
  String get mapping_sent_secure;

  /// No description provided for @btn_confirm_action.
  ///
  /// In en, this message translates to:
  /// **'Confirm Action'**
  String get btn_confirm_action;

  /// No description provided for @btn_cancel_action.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get btn_cancel_action;

  /// No description provided for @dns_error_title.
  ///
  /// In en, this message translates to:
  /// **'Server address unavailable'**
  String get dns_error_title;

  /// No description provided for @dns_error_body.
  ///
  /// In en, this message translates to:
  /// **'This network’s DNS could not resolve a domain ZenHome needs. Check your connection or DNS settings, then retry your previous action.'**
  String get dns_error_body;

  /// No description provided for @dns_check_again.
  ///
  /// In en, this message translates to:
  /// **'Check connection again'**
  String get dns_check_again;

  /// No description provided for @dns_open_settings.
  ///
  /// In en, this message translates to:
  /// **'Open network settings'**
  String get dns_open_settings;

  /// No description provided for @dns_still_unavailable.
  ///
  /// In en, this message translates to:
  /// **'The domain still cannot be resolved.'**
  String get dns_still_unavailable;

  /// No description provided for @dns_no_network.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet to check again.'**
  String get dns_no_network;

  /// No description provided for @dns_recovered.
  ///
  /// In en, this message translates to:
  /// **'Server address found. You can retry your action.'**
  String get dns_recovered;

  /// No description provided for @dns_return.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get dns_return;

  /// No description provided for @dns_settings_unavailable.
  ///
  /// In en, this message translates to:
  /// **'Open Network in your device settings to check the connection.'**
  String get dns_settings_unavailable;

  /// No description provided for @uiLanOnline.
  ///
  /// In en, this message translates to:
  /// **'LAN · Online'**
  String get uiLanOnline;

  /// No description provided for @uiCloudOnline.
  ///
  /// In en, this message translates to:
  /// **'Cloud · Online'**
  String get uiCloudOnline;

  /// No description provided for @uiBleBackup.
  ///
  /// In en, this message translates to:
  /// **'BLE · Backup'**
  String get uiBleBackup;

  /// No description provided for @uiConnectionCheck.
  ///
  /// In en, this message translates to:
  /// **'Check connection'**
  String get uiConnectionCheck;

  /// No description provided for @uiOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'You can view saved data. Reconnect the hub to control devices.'**
  String get uiOfflineBody;

  /// No description provided for @uiUnlinkedBody.
  ///
  /// In en, this message translates to:
  /// **'Link your hub to start controlling devices.'**
  String get uiUnlinkedBody;

  /// No description provided for @uiAllDevices.
  ///
  /// In en, this message translates to:
  /// **'All devices'**
  String get uiAllDevices;

  /// No description provided for @uiDevicesInRoom.
  ///
  /// In en, this message translates to:
  /// **'Devices · {room}'**
  String uiDevicesInRoom(String room);

  /// No description provided for @uiOnCount.
  ///
  /// In en, this message translates to:
  /// **'{on} on / {total}'**
  String uiOnCount(String on, String total);

  /// No description provided for @uiUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get uiUnknown;

  /// No description provided for @uiReadOnly.
  ///
  /// In en, this message translates to:
  /// **'View only'**
  String get uiReadOnly;

  /// No description provided for @uiSafetyLock.
  ///
  /// In en, this message translates to:
  /// **'Safety lock'**
  String get uiSafetyLock;

  /// No description provided for @uiLockedDescription.
  ///
  /// In en, this message translates to:
  /// **'{name} was turned off after repeated relay switching. Wait {seconds} seconds before trying again.'**
  String uiLockedDescription(String name, String seconds);

  /// No description provided for @uiIntentTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a command for {name}'**
  String uiIntentTitle(String name);

  /// No description provided for @uiIntentBody.
  ///
  /// In en, this message translates to:
  /// **'The hub has not confirmed the device state. Turn it on or off?'**
  String get uiIntentBody;

  /// No description provided for @uiLastKnown.
  ///
  /// In en, this message translates to:
  /// **'{state} (last known)'**
  String uiLastKnown(String state);

  /// No description provided for @uiQuickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick scenes'**
  String get uiQuickActions;

  /// No description provided for @uiSeeConnection.
  ///
  /// In en, this message translates to:
  /// **'View connection'**
  String get uiSeeConnection;

  /// No description provided for @uiSort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get uiSort;

  /// No description provided for @uiByName.
  ///
  /// In en, this message translates to:
  /// **'By name'**
  String get uiByName;

  /// No description provided for @uiByRoom.
  ///
  /// In en, this message translates to:
  /// **'By room'**
  String get uiByRoom;

  /// No description provided for @uiOnFirst.
  ///
  /// In en, this message translates to:
  /// **'On first'**
  String get uiOnFirst;

  /// No description provided for @uiStatusChanged.
  ///
  /// In en, this message translates to:
  /// **'The state just changed. Review it before sending a command.'**
  String get uiStatusChanged;

  /// No description provided for @uiHubStatus.
  ///
  /// In en, this message translates to:
  /// **'Hub connection'**
  String get uiHubStatus;

  /// No description provided for @uiHubSelect.
  ///
  /// In en, this message translates to:
  /// **'Select a home'**
  String get uiHubSelect;

  /// No description provided for @uiHubLinked.
  ///
  /// In en, this message translates to:
  /// **'Hub linked'**
  String get uiHubLinked;

  /// No description provided for @uiHubWifi.
  ///
  /// In en, this message translates to:
  /// **'Local network'**
  String get uiHubWifi;

  /// No description provided for @uiBleNearby.
  ///
  /// In en, this message translates to:
  /// **'In range'**
  String get uiBleNearby;

  /// No description provided for @uiHubBle.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth backup'**
  String get uiHubBle;

  /// No description provided for @uiHubCloud.
  ///
  /// In en, this message translates to:
  /// **'Remote connection'**
  String get uiHubCloud;

  /// No description provided for @uiRefreshWeather.
  ///
  /// In en, this message translates to:
  /// **'Refresh outdoor weather'**
  String get uiRefreshWeather;

  /// No description provided for @uiLastReading.
  ///
  /// In en, this message translates to:
  /// **'Last reading'**
  String get uiLastReading;

  /// No description provided for @uiViaServer.
  ///
  /// In en, this message translates to:
  /// **'Cloud · Server'**
  String get uiViaServer;

  /// No description provided for @uiHubApi.
  ///
  /// In en, this message translates to:
  /// **'The server responded. Direct hub presence is unconfirmed.'**
  String get uiHubApi;

  /// No description provided for @uiSafetyMessage.
  ///
  /// In en, this message translates to:
  /// **'{name} was turned off after repeated relay switching. Wait for the safety lock to end before trying again.'**
  String uiSafetyMessage(String name);

  /// No description provided for @uiQuickTimerConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Scheduled {action} for {name} in {minutes} minutes.'**
  String uiQuickTimerConfirmed(String action, String name, String minutes);

  /// No description provided for @uiDefaultOrder.
  ///
  /// In en, this message translates to:
  /// **'Original order'**
  String get uiDefaultOrder;

  /// No description provided for @uiOfflineReading.
  ///
  /// In en, this message translates to:
  /// **'Last reading'**
  String get uiOfflineReading;

  /// No description provided for @uiCancelIntent.
  ///
  /// In en, this message translates to:
  /// **'Cancel command'**
  String get uiCancelIntent;

  /// No description provided for @uiToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get uiToday;

  /// No description provided for @uiYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get uiYesterday;

  /// No description provided for @uiRecentCount.
  ///
  /// In en, this message translates to:
  /// **'{count} notifications'**
  String uiRecentCount(String count);

  /// No description provided for @uiFilterEmpty.
  ///
  /// In en, this message translates to:
  /// **'No notifications in this category'**
  String get uiFilterEmpty;

  /// No description provided for @uiNoticesUnread.
  ///
  /// In en, this message translates to:
  /// **'{count} unread notifications'**
  String uiNoticesUnread(String count);

  /// No description provided for @uiAutomationSummary.
  ///
  /// In en, this message translates to:
  /// **'Scenes, timers and schedules'**
  String get uiAutomationSummary;

  /// No description provided for @uiViewingOffline.
  ///
  /// In en, this message translates to:
  /// **'Viewing offline'**
  String get uiViewingOffline;

  /// No description provided for @uiOfflineUtilities.
  ///
  /// In en, this message translates to:
  /// **'You can view saved items. Reconnect to run or edit them.'**
  String get uiOfflineUtilities;

  /// No description provided for @uiReconnect.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get uiReconnect;

  /// No description provided for @uiRun.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get uiRun;

  /// No description provided for @uiSceneRunDenied.
  ///
  /// In en, this message translates to:
  /// **'You do not have access to all devices in this scene.'**
  String get uiSceneRunDenied;

  /// No description provided for @uiAutomationDenied.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to manage automations.'**
  String get uiAutomationDenied;

  /// No description provided for @uiAutomationNoDevices.
  ///
  /// In en, this message translates to:
  /// **'There are no devices you can control.'**
  String get uiAutomationNoDevices;

  /// No description provided for @uiDragScenes.
  ///
  /// In en, this message translates to:
  /// **'Press and hold a scene to reorder it.'**
  String get uiDragScenes;

  /// No description provided for @uiSceneName.
  ///
  /// In en, this message translates to:
  /// **'Scene name'**
  String get uiSceneName;

  /// No description provided for @uiSceneIcons.
  ///
  /// In en, this message translates to:
  /// **'Scene icon'**
  String get uiSceneIcons;

  /// No description provided for @uiIconNumber.
  ///
  /// In en, this message translates to:
  /// **'Icon {number}'**
  String uiIconNumber(String number);

  /// No description provided for @uiColorNumber.
  ///
  /// In en, this message translates to:
  /// **'Color {number}'**
  String uiColorNumber(String number);

  /// No description provided for @uiAutomationTitle.
  ///
  /// In en, this message translates to:
  /// **'Automation'**
  String get uiAutomationTitle;

  /// No description provided for @uiActiveUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Active and upcoming'**
  String get uiActiveUpcoming;

  /// No description provided for @uiTimerTitle.
  ///
  /// In en, this message translates to:
  /// **'Countdown'**
  String get uiTimerTitle;

  /// No description provided for @uiStartTimer.
  ///
  /// In en, this message translates to:
  /// **'Start timer'**
  String get uiStartTimer;

  /// No description provided for @uiTimerEmpty.
  ///
  /// In en, this message translates to:
  /// **'No timers yet'**
  String get uiTimerEmpty;

  /// No description provided for @uiTimerRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent timers'**
  String get uiTimerRecent;

  /// No description provided for @uiTimerCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get uiTimerCancelled;

  /// No description provided for @uiTimerDone.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get uiTimerDone;

  /// No description provided for @uiTimerCancelDenied.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to cancel this timer.'**
  String get uiTimerCancelDenied;

  /// No description provided for @uiTimerSetMany.
  ///
  /// In en, this message translates to:
  /// **'Set a timer for {count} devices in {minutes} minutes.'**
  String uiTimerSetMany(String count, String minutes);

  /// No description provided for @uiPickDevice.
  ///
  /// In en, this message translates to:
  /// **'Choose devices'**
  String get uiPickDevice;

  /// No description provided for @uiTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get uiTime;

  /// No description provided for @uiCustomTime.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get uiCustomTime;

  /// No description provided for @uiScheduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Schedules'**
  String get uiScheduleTitle;

  /// No description provided for @uiRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get uiRepeat;

  /// No description provided for @uiTurnsOn.
  ///
  /// In en, this message translates to:
  /// **'On time'**
  String get uiTurnsOn;

  /// No description provided for @uiTurnsOff.
  ///
  /// In en, this message translates to:
  /// **'Off time'**
  String get uiTurnsOff;

  /// No description provided for @uiByCreator.
  ///
  /// In en, this message translates to:
  /// **'Created by {name}'**
  String uiByCreator(String name);

  /// No description provided for @uiNoScheduleAccess.
  ///
  /// In en, this message translates to:
  /// **'You can only view this schedule.'**
  String get uiNoScheduleAccess;

  /// No description provided for @uiNoTimerAccess.
  ///
  /// In en, this message translates to:
  /// **'You can only view this timer.'**
  String get uiNoTimerAccess;

  /// No description provided for @uiAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get uiAutomatic;

  /// No description provided for @uiEveryDay.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get uiEveryDay;

  /// No description provided for @uiWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Weekdays'**
  String get uiWeekdays;

  /// No description provided for @uiWeekend.
  ///
  /// In en, this message translates to:
  /// **'Weekend'**
  String get uiWeekend;

  /// No description provided for @uiDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get uiDuration;

  /// No description provided for @uiActiveTimers.
  ///
  /// In en, this message translates to:
  /// **'Active timers'**
  String get uiActiveTimers;

  /// No description provided for @uiDeviceActions.
  ///
  /// In en, this message translates to:
  /// **'Device actions'**
  String get uiDeviceActions;

  /// No description provided for @uiEnable.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get uiEnable;

  /// No description provided for @uiDisable.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get uiDisable;

  /// No description provided for @uiSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Check your connection and try again.'**
  String get uiSaveError;

  /// No description provided for @uiDisplayMode.
  ///
  /// In en, this message translates to:
  /// **'Display mode'**
  String get uiDisplayMode;

  /// No description provided for @uiAccessSettings.
  ///
  /// In en, this message translates to:
  /// **'Home and access'**
  String get uiAccessSettings;

  /// No description provided for @uiAppearanceGroup.
  ///
  /// In en, this message translates to:
  /// **'Appearance and language'**
  String get uiAppearanceGroup;

  /// No description provided for @uiDevicesGroup.
  ///
  /// In en, this message translates to:
  /// **'Devices and Hub'**
  String get uiDevicesGroup;

  /// No description provided for @uiSupportGroup.
  ///
  /// In en, this message translates to:
  /// **'System and support'**
  String get uiSupportGroup;

  /// No description provided for @uiHouseSummary.
  ///
  /// In en, this message translates to:
  /// **'{name} · {count} rooms'**
  String uiHouseSummary(String name, String count);

  /// No description provided for @uiViewAccount.
  ///
  /// In en, this message translates to:
  /// **'View and edit profile'**
  String get uiViewAccount;

  /// No description provided for @uiFamilyCaption.
  ///
  /// In en, this message translates to:
  /// **'Invite people and manage device access'**
  String get uiFamilyCaption;

  /// No description provided for @uiWifiSettings.
  ///
  /// In en, this message translates to:
  /// **'Hub Wi-Fi setup'**
  String get uiWifiSettings;

  /// No description provided for @uiHubNetwork.
  ///
  /// In en, this message translates to:
  /// **'Set up the network or change the router'**
  String get uiHubNetwork;

  /// No description provided for @uiConfigureRelays.
  ///
  /// In en, this message translates to:
  /// **'Manage relays and mappings'**
  String get uiConfigureRelays;

  /// No description provided for @uiReportSettings.
  ///
  /// In en, this message translates to:
  /// **'Feedback and bug reports'**
  String get uiReportSettings;

  /// No description provided for @uiWelcomeHub.
  ///
  /// In en, this message translates to:
  /// **'Connect to Wi-Fi and link a Hub to this home.'**
  String get uiWelcomeHub;

  /// No description provided for @uiDeviceAccess.
  ///
  /// In en, this message translates to:
  /// **'Device access'**
  String get uiDeviceAccess;

  /// No description provided for @uiHubActions.
  ///
  /// In en, this message translates to:
  /// **'Choose an action for this Hub. Both reconfiguration and unlinking require verification.'**
  String get uiHubActions;

  /// No description provided for @uiCrashTest.
  ///
  /// In en, this message translates to:
  /// **'Test Crashlytics Realtime'**
  String get uiCrashTest;

  /// No description provided for @uiCrashCaption.
  ///
  /// In en, this message translates to:
  /// **'Send a test error to Firebase and the admin dashboard.'**
  String get uiCrashCaption;

  /// No description provided for @uiCrashOK.
  ///
  /// In en, this message translates to:
  /// **'Test log sent to Firebase and the admin dashboard.'**
  String get uiCrashOK;

  /// No description provided for @uiCrashFail.
  ///
  /// In en, this message translates to:
  /// **'Log not sent. Check your connection and try again.'**
  String get uiCrashFail;

  /// No description provided for @uiMemberLoad.
  ///
  /// In en, this message translates to:
  /// **'Loading members and invitations'**
  String get uiMemberLoad;

  /// No description provided for @uiRosterError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the list'**
  String get uiRosterError;

  /// No description provided for @uiMemberCount.
  ///
  /// In en, this message translates to:
  /// **'{count} active'**
  String uiMemberCount(String count);

  /// No description provided for @uiMemberPermissions.
  ///
  /// In en, this message translates to:
  /// **'Select a member to choose which devices they can control. Changes apply when saved.'**
  String get uiMemberPermissions;

  /// No description provided for @uiMemberHome.
  ///
  /// In en, this message translates to:
  /// **'{name} · Device access'**
  String uiMemberHome(String name);

  /// No description provided for @uiAutoEditor.
  ///
  /// In en, this message translates to:
  /// **'Allow editing automations'**
  String get uiAutoEditor;

  /// No description provided for @uiOwnerYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get uiOwnerYou;

  /// No description provided for @uiPendingPeople.
  ///
  /// In en, this message translates to:
  /// **'Sent invitations'**
  String get uiPendingPeople;

  /// No description provided for @uiAcceptInvite.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get uiAcceptInvite;

  /// No description provided for @uiDeclineInvite.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get uiDeclineInvite;

  /// No description provided for @uiMemberListHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a username or email to invite the first member.'**
  String get uiMemberListHint;

  /// No description provided for @uiNoInvitations.
  ///
  /// In en, this message translates to:
  /// **'No new invitations'**
  String get uiNoInvitations;

  /// No description provided for @uiMemberSave.
  ///
  /// In en, this message translates to:
  /// **'Device permissions updated.'**
  String get uiMemberSave;

  /// No description provided for @uiRevokeInvite.
  ///
  /// In en, this message translates to:
  /// **'Invitation to {name} revoked.'**
  String uiRevokeInvite(String name);

  /// No description provided for @uiReviewRole.
  ///
  /// In en, this message translates to:
  /// **'Role and permissions'**
  String get uiReviewRole;

  /// No description provided for @uiMemberRole.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get uiMemberRole;

  /// No description provided for @uiRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get uiRetry;

  /// No description provided for @uiPrivateAdmin.
  ///
  /// In en, this message translates to:
  /// **'Administrator access only'**
  String get uiPrivateAdmin;

  /// No description provided for @uiPrivateAdminDesc.
  ///
  /// In en, this message translates to:
  /// **'Changing the pin mapping can activate the wrong device. Continue only if you know the wiring layout.'**
  String get uiPrivateAdminDesc;

  /// No description provided for @uiWiringTitle.
  ///
  /// In en, this message translates to:
  /// **'Check the wiring before saving'**
  String get uiWiringTitle;

  /// No description provided for @uiWiringBody.
  ///
  /// In en, this message translates to:
  /// **'Check each room, device and GPIO pin against the wiring diagram. Changes apply to the Hub after saving.'**
  String get uiWiringBody;

  /// No description provided for @uiDraft.
  ///
  /// In en, this message translates to:
  /// **'Unsaved'**
  String get uiDraft;

  /// No description provided for @uiDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard changes'**
  String get uiDiscard;

  /// No description provided for @uiContinueEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get uiContinueEditing;

  /// No description provided for @uiEmptyPin.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid pin number.'**
  String get uiEmptyPin;

  /// No description provided for @uiPinSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Suggested pins'**
  String get uiPinSuggestions;

  /// No description provided for @uiRelayIdentity.
  ///
  /// In en, this message translates to:
  /// **'ID {id} · GPIO {pin}'**
  String uiRelayIdentity(String id, String pin);

  /// No description provided for @uiNameTaken.
  ///
  /// In en, this message translates to:
  /// **'Duplicate name'**
  String get uiNameTaken;

  /// No description provided for @uiPinTaken.
  ///
  /// In en, this message translates to:
  /// **'Currently used by'**
  String get uiPinTaken;

  /// No description provided for @uiConflictDevices.
  ///
  /// In en, this message translates to:
  /// **'Conflicting devices'**
  String get uiConflictDevices;

  /// No description provided for @uiRequiredStep.
  ///
  /// In en, this message translates to:
  /// **'Next step'**
  String get uiRequiredStep;

  /// No description provided for @uiLightIcon.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get uiLightIcon;

  /// No description provided for @uiFanIcon.
  ///
  /// In en, this message translates to:
  /// **'Fan'**
  String get uiFanIcon;

  /// No description provided for @uiSleepIcon.
  ///
  /// In en, this message translates to:
  /// **'Bedside lamp'**
  String get uiSleepIcon;

  /// No description provided for @uiWaterIcon.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get uiWaterIcon;

  /// No description provided for @uiPowerIcon.
  ///
  /// In en, this message translates to:
  /// **'Socket'**
  String get uiPowerIcon;

  /// No description provided for @uiTvIcon.
  ///
  /// In en, this message translates to:
  /// **'TV'**
  String get uiTvIcon;

  /// No description provided for @uiRelayUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unmapped'**
  String get uiRelayUnknown;

  /// No description provided for @uiRemoveRelay.
  ///
  /// In en, this message translates to:
  /// **'Remove from list'**
  String get uiRemoveRelay;

  /// No description provided for @uiTechID.
  ///
  /// In en, this message translates to:
  /// **'Device ID'**
  String get uiTechID;

  /// No description provided for @uiLocalDraft.
  ///
  /// In en, this message translates to:
  /// **'Saved locally'**
  String get uiLocalDraft;

  /// No description provided for @uiSyncProblem.
  ///
  /// In en, this message translates to:
  /// **'Could not sync with the Hub. Check the connection and save again.'**
  String get uiSyncProblem;

  /// No description provided for @uiSignalStrong.
  ///
  /// In en, this message translates to:
  /// **'Strong signal'**
  String get uiSignalStrong;

  /// No description provided for @uiSignalGood.
  ///
  /// In en, this message translates to:
  /// **'Good signal'**
  String get uiSignalGood;

  /// No description provided for @uiSignalWeak.
  ///
  /// In en, this message translates to:
  /// **'Weak signal'**
  String get uiSignalWeak;

  /// No description provided for @uiReportError.
  ///
  /// In en, this message translates to:
  /// **'Could not send the report. Check the connection and try again.'**
  String get uiReportError;

  /// No description provided for @uiVersionWaiting.
  ///
  /// In en, this message translates to:
  /// **'Checking the version'**
  String get uiVersionWaiting;

  /// No description provided for @uiVersionMissing.
  ///
  /// In en, this message translates to:
  /// **'Version information unavailable'**
  String get uiVersionMissing;

  /// No description provided for @uiVersionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not check for updates. Check the connection and try again.'**
  String get uiVersionUnavailable;

  /// No description provided for @uiNoFirmware.
  ///
  /// In en, this message translates to:
  /// **'No version reported by the Hub'**
  String get uiNoFirmware;

  /// No description provided for @uiInstalledVersion.
  ///
  /// In en, this message translates to:
  /// **'Installed version'**
  String get uiInstalledVersion;

  /// No description provided for @uiReleaseArchive.
  ///
  /// In en, this message translates to:
  /// **'Earlier releases'**
  String get uiReleaseArchive;

  /// No description provided for @uiNoReleaseNotes.
  ///
  /// In en, this message translates to:
  /// **'No release notes are available.'**
  String get uiNoReleaseNotes;

  /// No description provided for @uiTechnicalName.
  ///
  /// In en, this message translates to:
  /// **'App information'**
  String get uiTechnicalName;

  /// No description provided for @uiVersionCheckResult.
  ///
  /// In en, this message translates to:
  /// **'An update is available.'**
  String get uiVersionCheckResult;

  /// No description provided for @uiHubVersion.
  ///
  /// In en, this message translates to:
  /// **'Hub firmware'**
  String get uiHubVersion;

  /// No description provided for @uiBuildValue.
  ///
  /// In en, this message translates to:
  /// **'Build {number}'**
  String uiBuildValue(String number);

  /// No description provided for @uiRelease209.
  ///
  /// In en, this message translates to:
  /// **'Updated device cards, bottom navigation spacing and the Titanium label.'**
  String get uiRelease209;

  /// No description provided for @uiRelease208.
  ///
  /// In en, this message translates to:
  /// **'Separated warning and theme colors, adjusted tab transitions and the add device button.'**
  String get uiRelease208;

  /// No description provided for @uiRelease207.
  ///
  /// In en, this message translates to:
  /// **'Updated backgrounds, outlines and motion.'**
  String get uiRelease207;

  /// No description provided for @uiRelease206.
  ///
  /// In en, this message translates to:
  /// **'Updated data access rules and signature validation.'**
  String get uiRelease206;

  /// No description provided for @uiRelease205.
  ///
  /// In en, this message translates to:
  /// **'Refreshed weather, device cards and navigation.'**
  String get uiRelease205;

  /// No description provided for @uiRelease186.
  ///
  /// In en, this message translates to:
  /// **'Improved animation, local controls and synchronization after power loss.'**
  String get uiRelease186;

  /// No description provided for @uiRelease185.
  ///
  /// In en, this message translates to:
  /// **'Added administrator passkeys, release notes and language switching.'**
  String get uiRelease185;

  /// No description provided for @uiRelease184.
  ///
  /// In en, this message translates to:
  /// **'Fixed local Hub discovery on Android 16.'**
  String get uiRelease184;

  /// No description provided for @uiRelease183.
  ///
  /// In en, this message translates to:
  /// **'Improved synchronization across sign-in sessions.'**
  String get uiRelease183;

  /// No description provided for @uiRelease180.
  ///
  /// In en, this message translates to:
  /// **'Added app error monitoring to the admin dashboard.'**
  String get uiRelease180;

  /// No description provided for @uiRelease170.
  ///
  /// In en, this message translates to:
  /// **'Added dark mode and sensor charts.'**
  String get uiRelease170;

  /// No description provided for @uiOtaStopped.
  ///
  /// In en, this message translates to:
  /// **'Update stopped'**
  String get uiOtaStopped;

  /// No description provided for @uiOtaVerify.
  ///
  /// In en, this message translates to:
  /// **'Identity not verified. The Hub will keep its current version.'**
  String get uiOtaVerify;

  /// No description provided for @uiOtaPassword.
  ///
  /// In en, this message translates to:
  /// **'The administrator password was not verified. Hub settings are unchanged.'**
  String get uiOtaPassword;

  /// No description provided for @uiHubState.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get uiHubState;

  /// No description provided for @uiOtaSignature.
  ///
  /// In en, this message translates to:
  /// **'Package signature'**
  String get uiOtaSignature;

  /// No description provided for @uiOtaNoSignature.
  ///
  /// In en, this message translates to:
  /// **'Not supplied'**
  String get uiOtaNoSignature;

  /// No description provided for @uiOtaHasSignature.
  ///
  /// In en, this message translates to:
  /// **'Provided'**
  String get uiOtaHasSignature;

  /// No description provided for @uiHubBackOnline.
  ///
  /// In en, this message translates to:
  /// **'Hub reconnected'**
  String get uiHubBackOnline;

  /// No description provided for @uiPasswordRules.
  ///
  /// In en, this message translates to:
  /// **'{count} of 5 requirements met'**
  String uiPasswordRules(String count);

  /// No description provided for @uiRuleMet.
  ///
  /// In en, this message translates to:
  /// **'Met · {rule}'**
  String uiRuleMet(String rule);

  /// No description provided for @uiRuleMissing.
  ///
  /// In en, this message translates to:
  /// **'Missing · {rule}'**
  String uiRuleMissing(String rule);

  /// No description provided for @uiRecoverAccess.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get uiRecoverAccess;

  /// No description provided for @uiValidLogin.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email or phone number.'**
  String get uiValidLogin;

  /// No description provided for @uiOtpExpired.
  ///
  /// In en, this message translates to:
  /// **'The code expired. Request a new code to continue.'**
  String get uiOtpExpired;

  /// No description provided for @uiDateHint.
  ///
  /// In en, this message translates to:
  /// **'Day / month / year'**
  String get uiDateHint;

  /// No description provided for @uiSessionsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load signed-in devices'**
  String get uiSessionsUnavailable;

  /// No description provided for @uiSessionsRetry.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try loading the list again.'**
  String get uiSessionsRetry;

  /// No description provided for @uiSessionTrusted.
  ///
  /// In en, this message translates to:
  /// **'Trusted'**
  String get uiSessionTrusted;

  /// No description provided for @uiPagePosition.
  ///
  /// In en, this message translates to:
  /// **'Page {current} of {total}'**
  String uiPagePosition(String current, String total);

  /// No description provided for @uiIntroDevices.
  ///
  /// In en, this message translates to:
  /// **'2 devices'**
  String get uiIntroDevices;

  /// No description provided for @uiIntroRoutine.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get uiIntroRoutine;

  /// No description provided for @uiIntroRecent.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get uiIntroRecent;

  /// No description provided for @uiIntroMorning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get uiIntroMorning;

  /// No description provided for @uiIntroAccess.
  ///
  /// In en, this message translates to:
  /// **'New sign-in'**
  String get uiIntroAccess;

  /// No description provided for @uiIntroConnected.
  ///
  /// In en, this message translates to:
  /// **'Hub online'**
  String get uiIntroConnected;

  /// No description provided for @uiScanPermission.
  ///
  /// In en, this message translates to:
  /// **'Allow ZenHome to find nearby devices and turn on location to scan Wi-Fi.'**
  String get uiScanPermission;

  /// No description provided for @uiScanUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Check Wi-Fi and location permissions, then scan again.'**
  String get uiScanUnavailable;

  /// No description provided for @uiEnrollOwner.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet and sign in as the home owner before pairing the Hub.'**
  String get uiEnrollOwner;

  /// No description provided for @uiVerifiedHub.
  ///
  /// In en, this message translates to:
  /// **'Hub verified · {mac}'**
  String uiVerifiedHub(String mac);

  /// No description provided for @uiSetupTroubleshoot.
  ///
  /// In en, this message translates to:
  /// **'Check the Hub’s power and indicator light. Choose its ZenHome_Setup_… network in Wi-Fi settings, then try again.'**
  String get uiSetupTroubleshoot;

  /// No description provided for @uiSetupTarget.
  ///
  /// In en, this message translates to:
  /// **'{type} · The Hub will be linked only to this home'**
  String uiSetupTarget(String type);

  /// No description provided for @uiSetupStep.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of 4'**
  String uiSetupStep(String step);

  /// No description provided for @uiNearbyHubs.
  ///
  /// In en, this message translates to:
  /// **'Nearby Hubs'**
  String get uiNearbyHubs;

  /// No description provided for @uiNoNearbyHub.
  ///
  /// In en, this message translates to:
  /// **'No Hub found'**
  String get uiNoNearbyHub;

  /// No description provided for @uiManualSetup.
  ///
  /// In en, this message translates to:
  /// **'If you have joined the Hub’s Wi-Fi, check the connection to continue.'**
  String get uiManualSetup;

  /// No description provided for @uiSetupPasswordNote.
  ///
  /// In en, this message translates to:
  /// **'You’ll need this password to change Hub settings after pairing.'**
  String get uiSetupPasswordNote;

  /// No description provided for @uiSetupAdminPassword.
  ///
  /// In en, this message translates to:
  /// **'Admin password'**
  String get uiSetupAdminPassword;

  /// No description provided for @uiCancelPairing.
  ///
  /// In en, this message translates to:
  /// **'Cancel pairing'**
  String get uiCancelPairing;

  /// No description provided for @uiContinuePairing.
  ///
  /// In en, this message translates to:
  /// **'Keep pairing'**
  String get uiContinuePairing;

  /// No description provided for @uiPairFailed.
  ///
  /// In en, this message translates to:
  /// **'Check Wi-Fi, Hub power and home owner access, then try again.'**
  String get uiPairFailed;

  /// No description provided for @uiTimeRemaining.
  ///
  /// In en, this message translates to:
  /// **'{time} remaining'**
  String uiTimeRemaining(String time);

  /// No description provided for @uiRequestWifi.
  ///
  /// In en, this message translates to:
  /// **'Join network {ssid}'**
  String uiRequestWifi(String ssid);

  /// No description provided for @uiHandshakeRetry.
  ///
  /// In en, this message translates to:
  /// **'Check Hub response · {attempt}/{limit}'**
  String uiHandshakeRetry(String attempt, String limit);

  /// No description provided for @uiUpdateHelp.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again, or open the update link in your browser.'**
  String get uiUpdateHelp;

  /// No description provided for @uiInstallNow.
  ///
  /// In en, this message translates to:
  /// **'Install now'**
  String get uiInstallNow;

  /// No description provided for @uiUpdateResume.
  ///
  /// In en, this message translates to:
  /// **'Resume · {progress}'**
  String uiUpdateResume(String progress);

  /// No description provided for @uiUpdateReady.
  ///
  /// In en, this message translates to:
  /// **'Your update is ready to install.'**
  String get uiUpdateReady;

  /// No description provided for @uiGlassTitle.
  ///
  /// In en, this message translates to:
  /// **'Frosted glass'**
  String get uiGlassTitle;

  /// No description provided for @uiGlassCaption.
  ///
  /// In en, this message translates to:
  /// **'Blur the background of pop-ups and highlight the navigation bar.'**
  String get uiGlassCaption;

  /// No description provided for @uiGlassReduced.
  ///
  /// In en, this message translates to:
  /// **'Using solid surfaces to match your accessibility settings.'**
  String get uiGlassReduced;

  /// No description provided for @uiGlassSessionOnly.
  ///
  /// In en, this message translates to:
  /// **'This preference applies only to this session.'**
  String get uiGlassSessionOnly;

  /// No description provided for @uiDevices.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get uiDevices;

  /// No description provided for @uiDurationHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour} other{{count} hours}}'**
  String uiDurationHours(int count);

  /// No description provided for @uiDurationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 minute} other{{count} minutes}}'**
  String uiDurationMinutes(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'vi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'vi':
      return AppLocalizationsVi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
