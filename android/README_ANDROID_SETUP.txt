Neu ban tao platform Android bang flutter create . thi mo android/app/src/main/AndroidManifest.xml va them cac quyen sau truoc the <application>:
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
<uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" />

Trong <application>, neu chay backend HTTP localhost trong LAN, them android:usesCleartextTraffic="true" vao the application. Chi nen dung HTTP cho local development; khi trien khai that phai dung HTTPS va bo cleartext.

Trong AndroidManifest.xml, ben trong <application> them receiver de khoi phuc lich nhac sau khi khoi dong lai may:
<receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
<receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
    <intent-filter>
        <action android:name="android.intent.action.BOOT_COMPLETED" />
        <action android:name="android.intent.action.MY_PACKAGE_REPLACED" />
        <action android:name="android.intent.action.QUICKBOOT_POWERON" />
    </intent-filter>
</receiver>
