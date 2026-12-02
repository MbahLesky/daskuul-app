class AppStrings {
  const AppStrings._();

  static const String appName = 'Daskuul';
  static const String tagline = 'Your school day, connected.';

  // Sync badge
  static const String syncSaved = 'Saved';
  static const String syncSyncing = 'Syncing';
  static const String syncOffline = 'Offline';
  static const String syncWillSync = 'Will sync';
  static const String offlineBanner =
      'You are offline. Changes stay on this phone and will sync when you are back online.';
  static const String queuedSyncNotice =
      'Saved on this phone. Will sync automatically when back online.';

  // Common
  static const String loading = 'Loading...';
  static const String retry = 'Try again';
  static const String close = 'Close';
  static const String cancel = 'Cancel';
  static const String back = 'Back';
  static const String continueLabel = 'Continue';
  static const String save = 'Save';
  static const String signOut = 'Sign out';
  static const String emulatorBadge = 'Local emulator';
  static const String outOf20 = 'Out of 20';
  static const String copied = 'Copied';
  static const String copy = 'Copy';

  // Auth / M01 Sign in
  static const String signInTitle = 'Sign in';
  static const String continueWithGoogle = 'Continue with Google';
  static const String orDivider = 'or';
  static const String emailLabel = 'Email';
  static const String emailHint = 'Enter your email';
  static const String passwordLabel = 'Password';
  static const String passwordHint = 'Enter your password';
  static const String showPassword = 'Show password';
  static const String hidePassword = 'Hide password';
  static const String signInButton = 'Sign in';
  static const String signingIn = 'Signing in...';
  static const String forgotPassword = 'Forgot password?';
  static const String resetTitle = 'Reset password';
  static const String resetSubtitle =
      'Enter your email address and we will send a password reset link.';
  static const String resetButton = 'Send reset link';
  static const String resetSent =
      'Password reset link sent. Check your inbox or the Auth emulator logs.';
  static const String backToSignIn = 'Back to sign in';
  static const String missingEmailError = 'Enter your email address first.';
  static const String missingCredentialsError = 'Enter both your email and password.';

  // Demo mode ('Try as' prototype sign-in)
  static const String demoModeTitle = 'Demo mode';
  static const String demoModeSubtitle = 'Explore with fictional school data.';
  static const String tryAsTeacherMaths = 'Try as Teacher (Secondary Maths)';
  static const String tryAsTeacherMathsDesc = 'Emmanuel Tabe · Form 4A & 4B';
  static const String tryAsTeacherForm5 = 'Try as Teacher (Form 5A Maths)';
  static const String tryAsTeacherForm5Desc = 'Florence Ndi · Form 5A';
  static const String tryAsTeacherPrimary = 'Try as Teacher (Primary Class 5A)';
  static const String tryAsTeacherPrimaryDesc = 'Grace Neba · Class teacher model';
  static const String tryAsParentMulti = 'Try as Parent (Both schools)';
  static const String tryAsParentMultiDesc = 'Pauline Bih · Secondary & Primary switcher';
  static const String tryAsParentSecondary = 'Try as Parent (Link with code)';
  static const String tryAsParentSecondaryDesc = 'Samuel Achu · Ready for code BIHM2026';
  static const String tryAsStudent = 'Try as Student (Form 4A)';
  static const String tryAsStudentDesc = 'Mercy Bih · Read-only view';

  // Auth errors
  static const String authInvalidCredentials = 'Incorrect email or password.';
  static const String authInvalidEmail = 'Enter a valid email address.';
  static const String authUserDisabled = 'This account has been disabled.';
  static const String authTooManyRequests =
      'Too many attempts. Wait a moment and try again.';
  static const String authCancelled = 'Google sign-in was cancelled.';
  static const String authNetworkError =
      'Cannot reach the authentication service. Check your connection or emulator.';
  static const String authGenericError =
      'Unable to sign in. Check your details and try again.';

  // M02 Onboarding
  static const String step1Of2 = 'STEP 1 OF 2';
  static const String step2Of2 = 'STEP 2 OF 2';
  static String stepProgressLabel(int current, int total) =>
      'STEP $current OF $total';
  static const String stepAttendanceChoose = 'Confirm class & start';
  static const String stepAttendanceMark = 'Mark register & submit';
  static const String stepMarksDetails = 'Assessment details';
  static const String stepMarksEnter = 'Enter scores /20 & lock';
  static const String stepLinkCode = 'Enter your child\'s code';
  static const String stepLinkSearch = 'Send a link request';
  static const String stepLinkDone = 'Connected';
  static const String attendanceRegisterTip =
      'Everyone starts Present. Tap only students who are absent, late, or excused.';
  static const String marksEntryTip =
      'Enter scores out of 20, or tap ABS if a student missed the assessment.';
  static const String linkingToSchoolLabel = 'School';
  static const String differentSchoolAction = 'Different school?';
  static const String useActiveSchoolAction = 'Use current school';
  static const String takeAttendanceCta = 'Take attendance';
  static const String enterMarksCta = 'Enter marks';
  static String classesCountLabel(int count) =>
      '$count ${count == 1 ? 'class' : 'classes'}';
  static String sessionsTodayCountLabel(int count) =>
      '$count today';
  static String studentsCountLabel(int count) =>
      '$count ${count == 1 ? 'student' : 'students'}';
  static const String signInSubtitle =
      'Sign in as a teacher, parent, or student.';
  static const String onboardingRoleTitle = 'Who are you?';
  static const String onboardingRoleSubtitle =
      'Choose how you use Daskuul.';
  static const String onboardingRoleTeacherTitle = 'Teacher';
  static const String onboardingRoleTeacherDesc = 'Attendance and marks';
  static const String onboardingRoleParentTitle = 'Parent or guardian';
  static const String onboardingRoleParentDesc = 'Follow your child\'s progress';
  static const String onboardingRoleStudentTitle = 'Student';
  static const String onboardingRoleStudentDesc = 'View your learning progress';
  static const String onboardingAddAnotherLater =
      'You can add another role later.';
  static const String onboardingCodeTitle = 'Enter your code';
  static const String onboardingCodeSubtitle =
      'Connect securely to your school.';
  static const String onboardingSchoolIdLabel = 'School ID';
  static const String onboardingSchoolIdHint = 'e.g. demo-secondary-bamenda';
  static const String onboardingCodeLabel = 'Link code';
  static const String onboardingCodeHint = 'BH7K9M2P';
  static const String onboardingCodeHelper = 'Your school gave you this code';
  static const String onboardingCodePrivacyTitle = 'Keep your code private';
  static const String onboardingCodePrivacyBody =
      'Only use a code shared by your school. It connects you to the right school and role.';
  static const String onboardingNoCodeFindSchool = 'No code? Find my school';
  static const String onboardingRedeeming = 'Connecting...';
  static const String onboardingCodeInvalid =
      'This code is invalid, already used, revoked, or expired. Check with your school.';
  static const String onboardingCodeRequired =
      'Enter both the school ID and your 8-character code.';
  static const String onboardingOfflineError =
      'Connect to the internet to redeem a link code or submit a school request.';
  static const String onboardingStaffHelpTitle = 'Ask your school admin to link your account';
  static const String onboardingStaffHelpBody =
      'Share your account ID below with your school administrator so they can connect your teacher or student record.';
  static const String onboardingAccountIdLabel = 'Your account ID';
  static const String onboardingRefreshMemberships = 'Check for school link';
  static const String onboardingFindSchoolTitle = 'Find my school';
  static const String onboardingFindSchoolSubtitle =
      'Send a request to your school administrator to link your child.';
  static const String onboardingChildNameLabel = 'Child\'s full name';
  static const String onboardingChildNameHint = 'e.g. Mercy Bih';
  static const String onboardingRelationshipLabel = 'Relationship';
  static const String onboardingRelationshipHint = 'e.g. Mother, Father, Guardian';
  static const String onboardingSubmitRequest = 'Send link request';
  static const String onboardingRequestSentTitle = 'Request sent';
  static const String onboardingRequestSentBody =
      'Your school administrator will review and approve your request.';
  static const String onboardingRequestMissingFields =
      'Enter the school ID, your child\'s name, and your relationship.';
  static const String onboardingLinkSuccessTitle = 'School connected';
  static const String onboardingLinkSuccessBody =
      'Your child has been linked. You can now view live marks and published report cards.';
  static const String onboardingOpenApp = 'Continue to Daskuul';

  // School switcher / M03
  static const String switchSchoolTitle = 'Switch school';
  static const String loadingSchools = 'Loading your schools...';
  static const String schoolsErrorTitle = 'Could not load your schools';
  static const String noSchoolsTitle = 'No school linked yet';
  static const String noSchoolsDescription =
      'Connect your account with a school link code or request access.';
  static const String startOnboardingAction = 'Connect to a school';

  // Roles
  static const String roleSchoolAdmin = 'School admin';
  static const String roleTeacher = 'Teacher';
  static const String roleParent = 'Parent';
  static const String roleStudent = 'Student';

  // School statuses
  static const String statusPending = 'Pending approval';
  static const String statusActive = 'Active';
  static const String statusSuspended = 'Suspended';

  // Bottom Navigation (T01)
  static const String navHome = 'Home';
  static const String navAttendance = 'Attendance';
  static const String navMarks = 'Marks';
  static const String navProfile = 'Profile';
  static const String navSettings = 'Settings';

  // Teacher Home (T01)
  static const String greetingMorning = 'Good morning';
  static const String greetingAfternoon = 'Good afternoon';
  static const String greetingEvening = 'Good evening';
  static const String todayCardTitle = 'Today';
  static const String myClassesHeading = 'My classes';
  static const String todoHeading = 'To do';
  static const String attendanceAction = 'Attendance';
  static const String marksAction = 'Marks';
  static const String dailyRollCallLabel = 'Daily class register';
  static const String noClassesAssignedTitle = 'No classes assigned yet';
  static const String noClassesAssignedDesc =
      'Ask your school administrator to assign your classes and subjects in the admin dashboard.';
  static const String pendingSyncHomeNotice =
      'You have offline changes waiting to sync.';
  static const String schoolInactiveBanner =
      'This school is currently pending or suspended. Editing is disabled.';

  // Attendance (T02 & T03)
  static const String attendanceTitle = 'Attendance';
  static const String startAttendanceTitle = 'Start attendance';
  static const String startAttendanceSubtitle =
      'Check the session details before you begin.';
  static const String todaysAttendanceTitle = 'Today\'s attendance';
  static const String takeTodaysAttendancePrefix = 'Take today\'s attendance for';
  static const String oneRegisterWholeClass = 'One register for your whole class.';
  static const String classAndSubjectLabel = 'Class and subject';
  static const String classLabel = 'Class';
  static const String dateAndTimeLabel = 'Date and time';
  static const String topicCoveredLabel = 'Topic covered (optional)';
  static const String topicCoveredHint = 'e.g. Simultaneous equations';
  static const String savedLocallyNote =
      'Your register is saved on this phone as you work, even without internet.';
  static const String startSessionButton = 'Start session';
  static const String startingSession = 'Starting...';
  static const String recentSessionsHeading = 'Recent sessions';
  static const String noSessionsYet = 'No attendance sessions taken yet.';
  static const String markAllPresent = 'Mark all present';
  static const String submitAttendance = 'Submit attendance';
  static const String saveAttendanceEdits = 'Save attendance edits';
  static const String submitting = 'Submitting...';
  static const String attendanceSubmittedTitle = 'Attendance submitted';
  static const String attendanceSubmittedBody =
      'The register has been saved. You can still reopen and edit it if needed.';
  static const String attendanceOfflineSubmittedBody =
      'Saved on this phone. Will sync automatically when back online.';
  static const String backToHome = 'Back to home';
  static const String statusPresent = 'Present';
  static const String statusAbsent = 'Absent';
  static const String statusLate = 'Late';
  static const String statusExcused = 'Excused';
  static const String sessionOpen = 'Open';
  static const String sessionSubmitted = 'Submitted';
  static const String chooseAttendanceStatus = 'Attendance status';
  static const String noStudentsInClassTitle = 'No active students in this class';
  static const String noStudentsInClassDesc =
      'Ask your school administrator to import students for this class.';

  // Assessments & Marks (T05, T06, T07, T08)
  static const String marksTitle = 'Marks';
  static const String newAssessmentButton = '+ New';
  static const String createAssessmentTitle = 'New assessment';
  static const String createAssessmentSubtitle =
      'Marks are recorded out of 20 and save locally even offline.';
  static const String assessmentTypeLabel = 'Type';
  static const String assessmentQuiz = 'Quiz';
  static const String assessmentTest = 'Test';
  static const String assessmentExam = 'Exam';
  static const String assessmentTitleLabel = 'Title';
  static const String assessmentTitleHint = 'e.g. Test 1';
  static const String assessmentDateLabel = 'Date';
  static const String assessmentSequenceLabel = 'Sequence';
  static const String createAndEnterMarks = 'Create and enter marks';
  static const String noAssessmentsTitle = 'No assessments yet';
  static const String noAssessmentsDesc =
      'Tap + New to create a quiz, test, or exam and enter student marks.';
  static const String assessmentTitleRequired = 'Enter an assessment title.';
  static const String assessmentNoYearError =
      'Your school needs an active academic year with sequences before creating assessments.';

  static const String statusDraft = 'Draft';
  static const String statusUnlocked = 'Unlocked';
  static const String absLabel = 'ABS';
  static const String maxScoreError = 'Maximum is 20';
  static const String invalidScoreError = 'Enter 0 to 20 (max 2 decimals)';
  static const String saveDraftButton = 'Save draft';
  static const String draftSavedMessage = 'Draft saved locally.';
  static const String submitMarksButton = 'Submit marks';
  static const String marksLockedTitle = 'Marks locked';
  static const String marksLockedBody = 'Only your school admin can unlock them.';
  static const String submitConfirmTitle = 'Submit marks?';
  static const String submitConfirmBody =
      'Submitting locks these marks. Parents will see them right away. Only the school admin can unlock them.';
  static const String submitOfflineWarning =
      'You are offline. Your marks will sync when you are back online.';
  static const String submitAndLockButton = 'Submit and lock';
  static const String submitWhenOnlineButton = 'Submit when online';
  static const String submittedQueuedBanner =
      'Will sync when back online. Marks are locked on this phone.';
  static const String enteredByAdminBadge = 'Admin';

  // Profile / Settings
  static const String activeSchoolSection = 'Active school';
  static const String roleLabel = 'Role';
  static const String schoolStatusLabel = 'School status';
  static const String linkedSchoolsLabel = 'Linked schools';
  static const String switchSchoolAction = 'Switch school';
  static const String connectAnotherSchool = 'Connect another school';
  static const String offlineCacheReady = 'Offline cache enabled';
  static const String settingsTitle = 'Profile & Settings';
  static const String themeLabel = 'Theme';
  static const String themeDescription =
      'Light is the default. Dark follows your phone setting unless chosen here.';
  static const String themeLight = 'Light';
  static const String themeDark = 'Dark';
  static const String themeSystem = 'System';
  static const String accountSection = 'Account';
  static const String signedInAs = 'Signed in as';
  static const String connectionSection = 'Connection';
  static const String onlineStatus = 'Online';
  static const String offlineStatus = 'Offline (cached)';

  // Parent & Student (P01, P02, P03, P04, P05, P06)
  static const String navChildren = 'Children';
  static const String navProgress = 'Progress';
  static const String navMyProgress = 'My progress';

  static const String linkChildTitle = 'Link your child';
  static const String linkChildSubtitle =
      'Follow marks, attendance and report cards.';
  static const String linkChildCodeLabel = 'Child code';
  static const String linkChildCodeHelper =
      'Get this code from your child\'s school';
  static const String linkChildPrivacyTitle = 'A private connection';
  static const String linkChildPrivacyBody =
      'Your child\'s information is only visible to linked guardians and authorised school staff.';
  static const String linkButton = 'Link';
  static const String searchChildInstead = 'Search for my child instead';
  static const String linkAnotherChild = 'Link another child';
  static const String optionalClassLabel = 'Class (optional)';
  static const String anyClassOption = 'Not sure / choose later';

  static const String childLinkedTitle = 'Child linked';
  static const String childLinkedSubtitle =
      'You\'re ready to follow their progress.';
  static const String linkedBadge = 'Linked';
  static const String updatesFromSchoolTitle = 'Updates from school';
  static const String updatesFromSchoolBody =
      'New marks appear as soon as a teacher submits them. Report cards appear after the school publishes them.';
  static const String viewMarksButton = 'View marks';

  static const String childrenListTitle = 'My children';
  static const String noChildrenLinkedTitle = 'No children linked yet';
  static const String noChildrenLinkedDesc =
      'Enter the code from your child\'s school to follow their marks, attendance, and report cards.';
  static const String pendingLinkRequestsHeading = 'Your link requests';
  static const String requestStatusApproved = 'Approved';
  static const String requestStatusRejected = 'Rejected';

  static const String switchChildButton = 'Switch child';
  static const String chooseChildSheetTitle = 'Choose a child';
  static const String studentReadOnlyBadge = 'Student view (read-only)';
  static const String studentNoRecordTitle = 'Student record not linked yet';
  static const String studentNoRecordDesc =
      'Ask your school administrator to link your account to your student record.';

  static const String childTabOverview = 'Overview';
  static const String childTabMarks = 'Marks';
  static const String childTabAttendance = 'Attendance';
  static const String childTabReportCard = 'Report card';

  static const String latestMarksHeading = 'Latest marks';
  static const String viewAllMarksButton = 'View all marks';
  static const String noMarksPublishedYetTitle = 'No submitted marks yet';
  static const String noMarksPublishedYetDesc =
      'Marks appear here automatically as soon as a teacher submits an assessment.';
  static const String marksOnPublishOnlyTitle =
      'Marks are shared on published report cards';
  static const String marksOnPublishOnlyDesc =
      'Your school releases individual marks when report cards are published.';

  static const String attendanceThisTermHeading = 'Attendance this term';
  static const String attendancePresentSuffix = 'present';
  static const String attendanceEncouragementHigh = 'A strong start. Keep it up.';
  static const String attendanceEncouragementMid = 'Stay consistent each week.';
  static const String attendanceEncouragementLow =
      'Several absences recorded. Check with the school if needed.';
  static const String attendanceOffNotice =
      'Attendance tracking is turned off for this school.';
  static const String noAttendanceRecordsTitle = 'No attendance recorded yet';
  static const String noAttendanceRecordsDesc =
      'Attendance sessions taken by teachers will appear here automatically.';
  static const String filterAll = 'All';

  static const String marksBySubjectHeading = 'Marks by subject';
  static const String allSequencesLabel = 'All sequences';
  static const String newBadge = 'New';
  static const String notEnteredYet = 'Not entered yet';
  static const String scoreOutOfTwentySuffix = '/ 20';

  static const String reportCardHeading = 'Report card';
  static const String publishedBadge = 'Published';
  static const String reportCardNotPublishedTitle = 'Not published yet';
  static const String reportCardNotPublishedCardLine =
      'Report card not published yet';
  static const String reportCardPublishedCardLine = 'Report card published';
  static const String reportCardViewButton = 'View report card';
  static const String reportCardNothingToDo =
      'There\'s nothing you need to do. Check back here after publication.';
  static const String backToOverviewButton = 'Back to overview';
  static const String subjectColumnHeader = 'Subject';
  static const String markColumnHeader = 'Mark\n/20';
  static const String coefColumnHeader = 'Coef.';
  static const String weightedColumnHeader = 'Weighted';
  static const String averageHeading = 'Average';
  static const String classAverageLabel = 'Class average';
  static const String teacherCommentLabel = 'Teacher comment';
  static const String principalCommentLabel = 'Principal comment';
  static const String academicYearPrefix = 'Academic year';
  static const String noMarksDash = '—';

  static String scheduledPublishMessage(String formattedDate) =>
      'Your school will publish report cards on $formattedDate.';

  static String classRankLabel(int rank, int classSize) =>
      'Class rank $rank of $classSize';

  static String linkRequestStatusDisplay(String status) {
    switch (status) {
      case 'approved':
        return requestStatusApproved;
      case 'rejected':
        return requestStatusRejected;
      default:
        return statusPending;
    }
  }

  static String roleDisplay(String role) {
    switch (role) {
      case 'schoolAdmin':
        return roleSchoolAdmin;
      case 'teacher':
        return roleTeacher;
      case 'parent':
        return roleParent;
      case 'student':
        return roleStudent;
      default:
        return roleTeacher;
    }
  }

  static String schoolStatusDisplay(String status) {
    switch (status) {
      case 'pending':
        return statusPending;
      case 'suspended':
        return statusSuspended;
      default:
        return statusActive;
    }
  }

  static String attendanceStatusDisplay(String status) {
    switch (status) {
      case 'absent':
        return statusAbsent;
      case 'late':
        return statusLate;
      case 'excused':
        return statusExcused;
      default:
        return statusPresent;
    }
  }

  static String assessmentTypeDisplay(String type) {
    switch (type) {
      case 'quiz':
        return assessmentQuiz;
      case 'exam':
        return assessmentExam;
      default:
        return assessmentTest;
    }
  }

  static String assessmentStatusDisplay(String status) {
    switch (status) {
      case 'submitted':
        return sessionSubmitted;
      case 'unlocked':
        return statusUnlocked;
      default:
        return statusDraft;
    }
  }
}
