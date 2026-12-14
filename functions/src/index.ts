
// import {setGlobalOptions} from "firebase-functions";
// import {onDocumentCreated} from "firebase-functions/v2/firestore";
// import {defineSecret} from "firebase-functions/params";
// import {Resend} from "resend";
// import {initializeApp} from "firebase-admin/app";

// initializeApp();

// setGlobalOptions({maxInstances: 10});

// // Firebase secrets.
// const resendApiKey = defineSecret("RESEND_API_KEY");
// const notificationEmail = defineSecret("NOTIFICATION_EMAIL");

// /**
//  * Escapes HTML characters in user-provided values.
//  * @param {unknown} value The value to escape.
//  * @return {string} The escaped HTML string.
//  */
// function escapeHtml(value: unknown): string {
//   return String(value ?? "")
//     .replace(/&/g, "&amp;")
//     .replace(/</g, "&lt;")
//     .replace(/>/g, "&gt;")
//     .replace(/"/g, "&quot;")
//     .replace(/'/g, "&#039;");
// }

// /**
//  * Sends an email when a new sales representative registers.
//  */
// export const notifyNewSalesRepresentative = onDocumentCreated(
//   {
//     document: "reps/{uid}",
//     secrets: [resendApiKey, notificationEmail],
//   },
//   async (event) => {
//     const representative = event.data?.data();

//     if (!representative) {
//       console.log("No representative data found.");
//       return;
//     }

//     const resend = new Resend(resendApiKey.value());
//     const recipient = notificationEmail.value();

//     const name = escapeHtml(representative.name);
//     const email = escapeHtml(representative.email);
//     const phone = escapeHtml(representative.phone);
//     const status = escapeHtml(
//       representative.status || "pending",
//     );

//     const {data, error} = await resend.emails.send({
//       from: "Twins Handyman <Mathew@twinshandymanllc.com>",
//       to: [recipient],
//       subject: "New Sales Representative Registration",
//       html: `
//           <div style="font-family:Arial,sans-serif;
//             max-width:600px;margin:auto;">
//             <h2>New Sales Representative Registration</h2>
//             <p>A new sales representative has registered.</p>

//             <table style="border-collapse:collapse;width:100%;">
//               <tr>
//                 <td style="padding:10px;border:1px solid #ddd;">
//                   <strong>Name</strong>
//                 </td>
//                 <td style="padding:10px;border:1px solid #ddd;">
//                   ${name}
//                 </td>
//               </tr>
//               <tr>
//                 <td style="padding:10px;border:1px solid #ddd;">
//                   <strong>Email</strong>
//                 </td>
//                 <td style="padding:10px;border:1px solid #ddd;">
//                   ${email}
//                 </td>
//               </tr>
//               <tr>
//                 <td style="padding:10px;border:1px solid #ddd;">
//                   <strong>Phone</strong>
//                 </td>
//                 <td style="padding:10px;border:1px solid #ddd;">
//                   ${phone}
//                 </td>
//               </tr>
//               <tr>
//                 <td style="padding:10px;border:1px solid #ddd;">
//                   <strong>Status</strong>
//                 </td>
//                 <td style="padding:10px;border:1px solid #ddd;">
//                   ${status}
//                 </td>
//               </tr>
//             </table>

//             <p style="margin-top:20px;">
//               Twins Handyman LLC
//             </p>
//           </div>
//         `,
//     });

//     if (error) {
//       console.error("Resend email error:", error);
//       throw new Error(error.message);
//     }

//     console.log(
//       "Registration notification sent:",
//       data?.id,
//     );
//   },
// );


import {setGlobalOptions} from "firebase-functions";
import {onDocumentCreated} from "firebase-functions/v2/firestore";
import {defineSecret} from "firebase-functions/params";
import {Resend} from "resend";
import {initializeApp} from "firebase-admin/app";

initializeApp();

setGlobalOptions({maxInstances: 10});

const resendApiKey = defineSecret("RESEND_API_KEY");
const notificationEmail = defineSecret("NOTIFICATION_EMAIL");

/**
 * Escapes HTML characters in user-provided values.
 * @param {unknown} value The value to escape.
 * @return {string} The escaped HTML string.
 */
function escapeHtml(value: unknown): string {
  return String(value ?? "")
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#039;");
}

/**
 * Sends admin and applicant emails when a sales representative registers.
 */
export const notifyNewSalesRepresentative = onDocumentCreated(
  {
    document: "reps/{uid}",
    secrets: [resendApiKey, notificationEmail],
  },
  async (event) => {
    const representative = event.data?.data();

    if (!representative) {
      console.log("No representative data found.");
      return;
    }

    const resend = new Resend(resendApiKey.value());

    const adminEmail = notificationEmail.value();
    const applicantEmail = String(representative.email ?? "").trim();

    if (!applicantEmail) {
      throw new Error("Applicant email is missing.");
    }

    const name = escapeHtml(representative.name);
    const email = escapeHtml(applicantEmail);
    const phone = escapeHtml(representative.phone);
    const status = escapeHtml(representative.status || "pending");

    // Email 1: Notification to the business admin.
    const adminResult = await resend.emails.send({
      from: "Twins Handyman <Mathew@twinshandymanllc.com>",
      to: [adminEmail],
      subject: "New Sales Representative Registration",
      html: `
        <div style="font-family:Arial,sans-serif;
          max-width:600px;margin:auto;color:#333;">
          <h2 style="color:#10233A;">
            New Sales Representative Registration
          </h2>

          <p>A new sales representative has submitted an application.</p>

          <table style="border-collapse:collapse;width:100%;">
            <tr>
              <td style="padding:10px;border:1px solid #ddd;">
                <strong>Name</strong>
              </td>
              <td style="padding:10px;border:1px solid #ddd;">
                ${name}
              </td>
            </tr>
            <tr>
              <td style="padding:10px;border:1px solid #ddd;">
                <strong>Email</strong>
              </td>
              <td style="padding:10px;border:1px solid #ddd;">
                ${email}
              </td>
            </tr>
            <tr>
              <td style="padding:10px;border:1px solid #ddd;">
                <strong>Phone</strong>
              </td>
              <td style="padding:10px;border:1px solid #ddd;">
                ${phone}
              </td>
            </tr>
            <tr>
              <td style="padding:10px;border:1px solid #ddd;">
                <strong>Status</strong>
              </td>
              <td style="padding:10px;border:1px solid #ddd;">
                ${status}
              </td>
            </tr>
          </table>

          <p style="margin-top:20px;">
            Please review this application in the admin portal.
          </p>

          <p><strong>Twins Handyman LLC</strong></p>
        </div>
      `,
    });

    if (adminResult.error) {
      console.error("Admin notification error:", adminResult.error);
      throw new Error(adminResult.error.message);
    }

    console.log("Admin notification sent:", adminResult.data?.id);

    // Email 2: Registration confirmation to the applicant.
    const applicantResult = await resend.emails.send({
      from: "Twins Handyman <Mathew@twinshandymanllc.com>",
      to: [applicantEmail],
      subject: "Your Sales Representative Application Has Been Received",
      html: `
        <div style="font-family:Arial,sans-serif;
          max-width:600px;margin:auto;color:#333;line-height:1.6;">

          <div style="background:#10233A;padding:24px;
            text-align:center;color:white;">
            <h2 style="margin:0;">Twins Handyman LLC</h2>
          </div>

          <div style="padding:24px;">
            <h2 style="color:#10233A;">Hello ${name},</h2>

            <p>
              Thank you for applying to become a sales representative
              with Twins Handyman LLC.
            </p>

            <p>
              We have successfully received your registration application.
              Our administration team will review your information.
            </p>

            <div style="background:#fff7df;border-left:4px solid #F5B800;
              padding:15px;margin:20px 0;">
              <strong>Application Status: Pending Review</strong>
            </div>

            <p>
              You will receive another email when there is an update
              regarding your application.
            </p>

            <p>
              Please wait for approval before attempting to access
              your sales representative account.
            </p>

            <p>
              Thank you for your interest in working with us.
            </p>

            <p>
              Best regards,<br/>
              <strong>Twins Handyman LLC Team</strong>
            </p>
          </div>

          <div style="background:#f5f5f5;padding:15px;
            text-align:center;font-size:12px;color:#666;">
            © Twins Handyman LLC. All rights reserved.
          </div>
        </div>
      `,
    });

    if (applicantResult.error) {
      console.error(
        "Applicant confirmation email error:",
        applicantResult.error,
      );
      throw new Error(applicantResult.error.message);
    }

    console.log(
      "Applicant confirmation sent:",
      applicantResult.data?.id,
    );
  },
);
