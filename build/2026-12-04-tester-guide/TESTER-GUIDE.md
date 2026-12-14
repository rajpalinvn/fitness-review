# FitnessLabs: Guide for Testers

Test site: **https://crm-test.innovanafitnesslabs.com**
Client app: **https://crm-test.innovanafitnesslabs.com/client/login**

This guide is for people who test the app. You do not need to know how it is built.
- **"Not built yet"** means the part is planned but you cannot test it yet.
- **"Check"** means the name on the screen may be a little different. Use the closest one you see.

---

## 0. Rules (read first)

1. Use **made-up people only**. Never type the name, phone number or email of a real customer.
2. Use mobile numbers from the fake range only: **90000 00001 to 90000 09999**.
3. Use fake emails only, for example `test1@example.com`.
4. Put **"TEST"** at the start of every name, for example "TEST Ravi Kumar".
5. Do not take real money. When you record a payment, record a small amount, for example ₹100.
6. Many people test at the same time. Do not change or delete records that someone else made unless you agreed to.
7. Keep your password to yourself. Do not share sign-ins.

---

## 1. Start: first sign-in and setup (CEO)

Rajpal gives you the CEO sign-in.

### 1.1 Sign in
1. Open the test site.
2. Type the email and password from Rajpal.
3. The app asks you to set a new password. Choose one and save.
4. **You should see:** the **Today** page and the menu on the left.

### 1.2 Setup, in this order
Do these steps once, in this order. Later steps need the earlier ones.

**Step 1: Branches**
1. Menu: **Administration › Branches**.
2. Add 2 branches, for example "TEST Andheri" and "TEST Bandra".
3. **You should see:** both branches in the list.

**Step 2: Staff (one person for each role)**
1. Menu: **Administration › Staff**.
2. Add one person for each role: Regional Manager, Club Manager, Sales Manager, Sales Executive, MXM, Trainer, Finance.
3. Give each person their branch or branches. A Regional Manager and Finance can have both branches.
4. Write down each email and first password, and give them to the tester who will use that role.
5. **You should see:** each person in the list with the right role and branch.
6. **Check:** a branch with no Club Manager shows a warning. That is normal.

**Step 3: Packages**
1. Menu: **Club setup › Packages**.
2. Add at least one of each:
   - a **Membership** (for example 12 months);
   - a **PT** package (a number of sessions);
   - a **Premium PT** package;
   - a **Trial** package (for example 3 days).
3. Set the price and the GST rate for each.
4. **You should see:** the packages in the list, with the price and GST.

**Step 4: Accessories and stock**
1. Menu: **Club setup › Items**.
2. Add a few accessories, for example "TEST Shaker" and "TEST Towel", with a price.
3. Add stock for each branch.
4. **You should see:** the stock count for each branch.

**Step 5: Key fob deposit**
1. Menu: **Club setup › Items**. Find the **Key fob** item.
2. Set the deposit amount, for example ₹300.
3. **Check:** the key fob has 0% GST. Tell Rajpal if it shows something else.

**Step 6: PT sessions policy**
1. Menu: **Club setup › PT sessions**.
2. Look at the rules and set them:
   - how early a client must cancel;
   - how long the trainer waits before a no-show;
   - how long someone has to raise a dispute.
3. Save.
4. **You should see:** a new version of the policy. Old bookings keep the old rules.

**Step 7: Follow-up types and outcomes**
1. Menu: **Club setup › Follow-up types and outcomes**.
2. Look at the list. Add one type and one outcome of your own.
3. Also look at **Lost reasons**, **No sale reasons** and **Lead sources**.
4. **Check:**
   - you can rename a system reason, but you cannot switch it off;
   - "Trial not attended" is a system reason.

**Step 8: Permissions (look only)**
1. Menu: **Administration › Permissions**.
2. Look at what each role can do. Change something only if Rajpal asks you to.

---

## 2. Tests for each role

Sign in as the role named in each section. Each test lists steps, then **"You should see"**.
If what you see is different, report a bug (see section 4).

### 2.1 CEO
The CEO sees all branches and can do everything.

**A. See everything**
1. Open **Leads**, **Clients** and **Follow-ups**.
2. **You should see:** records from both branches.

**B. Activity**
1. Make any change, for example rename a lead.
2. Open **Administration › Activity**.
3. **You should see:** your change, with your name and the time.

**C. Collections**
1. Open **Reports › Collections**.
2. **You should see:** today's payments from both branches, with GST, and an **Export CSV** button.

### 2.2 Regional Manager (RM)
The RM sees only the branches given to them.
1. Open **Leads** and **Clients**.
2. **You should see:** records from your branches only.
3. Ask the CEO to remove one of your branches. Sign out and in again.
4. **You should see:** that branch's records are gone.

### 2.3 Club Manager (CM)
The CM runs one club.
1. Open **Today**.
2. **You should see:** today's follow-ups, trials and PT issues for your club.
3. Open **Leads**. Give a lead to a different Sales Executive.
4. **You should see:** the lead moves to that person.
5. Decide a PT session dispute (see 2.7 G).

### 2.4 Sales Manager (SM)
The SM leads the sales team of one club.
1. Open **Leads**.
2. **You should see:** the leads of the whole team in your club.
3. Give a discount on a sale that is above your limit.
4. **You should see:** the app stops you or asks for approval.

### 2.5 Sales Executive (SE): the main sales flow
Do this whole flow with one made-up lead.

**A. New lead**
1. Open **Leads** and add a new lead: "TEST <name>", mobile 90000 0xxxx, a lead source.
2. **You should see:** the lead in your list. Its profile has a timeline that shows "Lead created".

**B. Follow-ups**
1. On the lead, add a follow-up for today.
2. Open **Follow-ups**. Find it and close it with an outcome.
3. **You should see:** the outcome in the lead's timeline, and a next follow-up if the outcome asks for one.

**C. Trial (membership trial)**
1. On the lead, choose **Book trial**.
2. Pick the trial package and the dates.
3. **You should see:** the trial on the lead and on **Today** on the trial days.

**D. Convert and pay**
1. On the lead, choose **Convert** (sell).
2. Pick a membership package. Add an accessory and the key fob deposit if needed.
3. Take a payment: cash, card or UPI. Try paying part now and the rest later.
4. **You should see:**
   - the lead becomes a **Client**;
   - the bill shows each line with its GST;
   - a part payment shows the amount still due.

**E. Renewal**
1. Open the client and choose **Renew**.
2. Pick a package and take the payment.
3. **You should see:** the new plan starts when the old one ends, and the bill shows GST.

**F. Search another branch and "Sell here"**
1. Search for a mobile number from a lead in the other branch.
2. **You should see:** the person is found, but you see only basic details.
3. Use **Sell here** to sell to that person in your branch.
4. **You should see:**
   - the sale goes to your branch;
   - the other branch can see that it happened;
   - a note is needed.

**G. Lost**
1. Mark a lead as **Lost**, with a reason.
2. **You should see:** the lead leaves your active list and the reason shows on its timeline.

### 2.6 MXM (fitness floor manager): the PT flow
Do this with one lead or client.

**A. PT interest**
1. A Sales Executive sends **PT interest** from a lead to the MXM.
2. Sign in as the MXM.
3. **You should see:** the interest on **Today**.

**B. Assessment and PT trial (several days)**
1. Open the interest and start the assessment.
2. Book a **PT trial** with a trainer for several days. Book only when free slots exist.
3. **You should see:**
   - the days in date order;
   - the status "PT trial booked".

**C. Day log**
1. On each trial day, open the day and fill in:
   - came or did not come;
   - weight and the body values (waist, chest, hips, arms, thighs);
   - a note.
2. **You should see:**
   - "PT trial day 1 of 3" on the timeline;
   - if "did not come" is picked, the body values are cleared.
3. **Check:** cancel one day. The day numbers in the list and on the timeline must match.

**D. Fitness form**
1. Fill in the fitness form: goals, health and BMI.
2. **You should see:**
   - the status changes to **Assessed**;
   - a list of form edits shows who changed which field;
   - health answers are hidden from sales staff.

**E. Quote**
1. Make a PT quote: package, price, and how long it is valid.
2. **You should see:** the quote on the lead. Sales can sell from it.

**F. Bill**
1. As the Sales Executive, sell from the quote.
2. **You should see:** the PT bill with GST, and the PT sessions added to the client.

**G. No sale**
1. Leave a round with no quote or no sale.
2. **You should see:** after the set number of days, it closes as **No sale** with a reason. This happens at night.

### 2.7 Trainer

**A. Availability**
1. Open **Trainer availability**.
2. Set your working hours for the week.
3. **You should see:** your free slots.

**B. Leave**
1. Add a day of leave.
2. **You should see:** no free slots on that day. A client cannot book you then.

**C. PT session request**
1. The client (or staff) asks for a session.
2. Open **PT › Trainer sessions** (**check** the name).
3. **You should see:** the request.

**D. Accept**
1. Accept the request.
2. **You should see:** the session as **Booked**. The client gets a notice.

**E. Done with PIN**
1. At the session, ask the client for their 4-digit PIN. The client sees it in the client app.
2. Type the PIN and mark the session **Done**.
3. **You should see:**
   - Done, and one session used from the client's plan;
   - a wrong PIN is refused.

**F. Late cancel and no-show**
1. Ask the client to cancel close to the start time, later than the policy allows.
2. **You should see:** "Late cancel", and the session counts as used.
3. For another session, the client does not come.
4. **You should see:** after the wait time, the session becomes **No-show** on its own.

**G. Dispute**
1. On a no-show, the client says "I was there". Or the client says "Trainer didn't come".
2. **You should see:**
   - the dispute on the Club Manager's **Today**;
   - the CM or MXM can approve or reject it.
3. **Check:** a trainer cannot decide a dispute about their own session.

### 2.8 Finance
1. Open **Reports › Collections**.
2. Pick a date range and a branch.
3. **You should see:**
   - every payment;
   - refunds as minus amounts;
   - GST for each line;
   - a total.
4. Press **Export CSV** and open the file.
5. **You should see:** the same rows as on the screen.
6. **Cash drawer / Close day:** not built yet. You can test it after it is released.

### 2.9 Client (client app)
Rajpal gives you the sign-in code.

**A. Sign in**
1. Open **/client/login**.
2. Type the client's mobile number and the code.
3. **You should see:** the client **Home** page.
4. Type a wrong code.
5. **You should see:** a clear error. After many tries you are locked out for a while.

**B. Book a session**
1. Open **Book**.
2. Pick a free slot.
3. **You should see:** a request that waits for the trainer.

**C. My sessions**
1. Open **My sessions**.
2. **You should see:**
   - your sessions with their status;
   - the PIN for a booked session.
3. Cancel a session early.
4. **You should see:** "Cancelled", and the session is not counted as used.

**D. Only your own data**
1. **You should see:** only your own plan and sessions, never another client's.

**E. Staff and client sign-ins are separate**
1. Sign in as a client in a browser where staff is not signed in.
2. **Check:** if one browser is shared by staff and clients, a wrong client code can sign the screen out. This is a known problem; report it only if you see something new.

### 2.10 Key fob and accessories (any sales role)
1. Sell a key fob with the deposit to a client.
2. **You should see:** the deposit on the bill at 0% GST, and the fob linked to the client.
3. Sell an accessory.
4. **You should see:** the stock for that branch goes down by 1.
5. Try to sell more than the stock.
6. **You should see:** the app stops you or warns you.

### 2.11 GST on the bill (check on every sale)
1. Sell one package at ₹24,000 with 5% GST included in the price.
2. **You should see:** GST ₹1,142.86 and a taxable amount of ₹22,857.14.
3. Sell a package (5%) and an accessory (18%) on the same bill.
4. **You should see:** each line has its own GST, and the total equals the sum of the lines.

---

## 3. Not ready yet (do not test)
- Trainer payout
- Refund policy (only the key fob deposit refund exists)
- Upgrading a plan
- Moving a plan to another person or branch
- WhatsApp messages
- SMS and email messages
- Cash drawer and Close day (in Collections)
- The "Report a bug" button (coming in the next release)
- Real client sign-in with a one-time code (the test uses a fixed code from Rajpal)

---

## 4. How to report a bug

**Now:** send it to Rajpal.
**Next release:** use the **Report a bug** button in the app.

Write these four things:
1. **Steps:** what you did, one step per line. Include your role and branch.
2. **Expected:** what you thought would happen.
3. **What happened:** what you actually saw. Copy any error message word for word.
4. **Screenshot:** of the whole screen, with the date and time.

Example:
> Role: Sales Executive, TEST Andheri.
> 1. Opened lead TEST Ravi. 2. Pressed Convert. 3. Picked "12 months". 4. Pressed Pay.
> Expected: the bill shows GST.
> What happened: the GST shows ₹0.
> Screenshot attached. 4 Dec, 3:10 pm.

One bug per report, please.
