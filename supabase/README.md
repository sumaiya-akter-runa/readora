# Readora backend: step B2 (tables and security)

You need a Supabase project first (step B1). Then:

1. Supabase dashboard -> **SQL Editor** -> **New query**.
2. Open `01_schema.sql`, copy everything, paste, press **Run**. It should say "Success".
3. New query again. Open `02_seed_books.sql`, copy everything, paste, **Run**.
4. Check: **Table Editor** -> `books` should show 100 rows. Or run this in the SQL Editor:

   select is_premium, count(*) from public.books group by is_premium;

   Expected: false = 80, true = 20.
5. Check security: **Authentication -> Policies** (or Table Editor) should show **RLS enabled**
   on every table. If any table says "RLS disabled", tell me before going on.

Never put the `sb_secret_...` or `service_role` key in the app, in GitHub, or in a chat.
The app uses only the Project URL and the publishable key (`sb_publishable_...`).

## Run the app against your project

    flutter pub get
    flutter run --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co --dart-define=SUPABASE_KEY=sb_publishable_YOUR_KEY

The debug console should print `Supabase connected`.


---

# Step B2: real login

## 1. Run the SQL
SQL Editor -> New query -> paste `03_auth.sql` -> Run. It should say Success.

## 2. Turn OFF email confirmation (for testing only)
Supabase -> **Authentication** -> **Sign In / Providers** -> **Email** -> switch **Confirm email** OFF -> Save.
Without this, sign-up waits for a confirmation email. Supabase's built-in email sender is
very limited (a few emails per hour, and only to your own team address), so it is not
meant for real users. Before launch, add your own email service (Authentication -> SMTP
Settings; Resend, Brevo or similar) and switch Confirm email back ON.

## 3. Reset password email (so the code is in the email)
Authentication -> **Email Templates** -> **Reset password**. Replace the body with:

    <h2>Reset your Readora password</h2>
    <p>Your code: <strong>{{ .Token }}</strong></p>

Save. The app asks for this code and the new password (no web page needed).

## 4. Test
1. Run the app, Profile -> Login -> Sign up (name, email, password of 6+ characters).
2. In Supabase: **Authentication -> Users** should show the new user, and
   **Table Editor -> profiles** should show a row for them.
3. Profile -> Logout -> Login again with the same email and password.
4. Close the app completely and open it again: you should still be logged in.
5. Wrong password should say "Wrong email or password."


---

# Google sign-in (browser flow)

The app opens Google's page in the browser; after you choose an account, Android sends you
back to the app through the link `io.supabase.readora://login-callback`.

## 1. Google Cloud (console.cloud.google.com)
1. Project `Readora` -> **Google Auth Platform** -> set up the consent screen (External).
   While it says "Testing", add your Gmail under **Audience -> Test users**.
2. **Clients -> Create client -> Web application**.
   Authorized redirect URI (exactly):
   `https://oxlpaetplwdzyamzvdeo.supabase.co/auth/v1/callback`
3. Copy the **Client ID** and **Client secret**. (No Android client or SHA-1 is needed for this flow.)

## 2. Supabase
1. **Authentication -> Sign In / Providers -> Google**: Enable, paste Client ID and Client secret, Save.
2. **Authentication -> URL Configuration -> Redirect URLs -> Add URL**:
   `io.supabase.readora://login-callback` -> Save.
3. SQL Editor: run `04_google.sql`.

## 3. Android: `android/app/src/main/AndroidManifest.xml`
Inside the `<activity android:name=".MainActivity" ...>` tag, next to the existing
`<intent-filter>`, add:

    <intent-filter>
        <action android:name="android.intent.action.VIEW" />
        <category android:name="android.intent.category.DEFAULT" />
        <category android:name="android.intent.category.BROWSABLE" />
        <data android:scheme="io.supabase.readora" android:host="login-callback" />
    </intent-filter>

Then fully stop and run the app again (hot reload does not pick up manifest changes).

If you change the app's package name before release, nothing here changes: the link
scheme stays `io.supabase.readora`.


---

# Real subscriptions (step S1: the server decides who is premium)

1. SQL Editor -> New query -> paste `05_subscription.sql` -> Run.
2. Run the app, log in. Open a premium book (a crown on the cover): the app says to subscribe,
   and Subscribe shows "Payments are opening soon" (nobody gets premium for free any more).
3. Give your test account premium: use the first TESTING block at the bottom of `05_subscription.sql`
   (put your email in). In the app press **Already subscribed? Check status**, or just bring the
   app back to the front: premium switches on and the book opens.
4. Run the "Take it away again" block: after a refresh the book locks again.
5. Account **B** with no subscription: a premium book must NOT open for it.

Premium files in private storage (later, when you have cleaned / licensed EPUBs):
Storage -> `epubs` -> upload `dracula.epub`, then run the `update public.book_files ...` block.
