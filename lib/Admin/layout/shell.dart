import 'package:admin_twinhandymans_llc/Admin/pages/role.dart';
import 'package:admin_twinhandymans_llc/Sale_System/Sale_Admin/admin_sales_dashboard.dart';
import 'package:admin_twinhandymans_llc/Sale_System/admin_approval.dart';
import 'package:admin_twinhandymans_llc/Sale_System/Sale_Admin/Admin_Leads.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/app_controller.dart';
import '../pages/calendar/calendar_page.dart';
import '../pages/customers/customers_page.dart';
import '../pages/dashboard/dashboard_page.dart';
import '../pages/documents/documents_page.dart';
import '../pages/invoices/invoices_page.dart';
import '../pages/jobs/jobs_page.dart';
import '../pages/messages/messages_page.dart';
import '../pages/payments/payments_page.dart';
import '../pages/quotes/quotes_page.dart';
import '../pages/reports/reports_page.dart';
import '../pages/requests/requests_page.dart';
import '../pages/reviews/reviews_page.dart';
import '../pages/settings/settings_page.dart';
import '../pages/users/users_page.dart';
import 'side_nav.dart';
import 'top_bar.dart';

class Shell extends StatelessWidget {
  const Shell({super.key});

  Widget _page(int i) {
    switch (i) {
      case Pg.dashboard:
        // return const RepManagementPage();
        return const DashboardPage();
      case Pg.customers:
        // return const AdminSalesDashboard();

        return const CustomersPage();
      case Pg.requests:
        return const RequestsPage();
      case Pg.quotes:
        return const QuotesPage();
      case Pg.jobs:
        return const JobsPage();
      case Pg.calendar:
        return const CalendarPage();
      case Pg.invoices:
        return const InvoicesPage();
      case Pg.payments:
        return const PaymentsPage();
      case Pg.messages:
        return const MessagesPage();
      case Pg.documents:
        return const RepManagementPage();
      case Pg.reviews:
        return const AdminSalesDashboard();
      case Pg.reports:
        return const ReportsPage();
      case Pg.users:
        return const UsersPage();
      default:
        return const SettingsPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.find<AppController>();
    final rc = RoleController.ensure();

    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final mobile = w < 760;
        final extended = w >= 1150;
        return Scaffold(
          drawer: mobile
              ? const Drawer(
                  shape: RoundedRectangleBorder(),
                  child: SideNav(extended: true, inDrawer: true),
                )
              : null,
          body: Row(
            children: [
              if (!mobile) SideNav(extended: extended),
              Expanded(
                child: Column(
                  children: [
                    TopBar(mobile: mobile),
                    Expanded(
                      child: Obx(() {
                        // Role guard: unknown role or forbidden page -> dashboard
                        if (rc.role.value.isEmpty) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        final p = rc.canOpen(c.page.value)
                            ? c.page.value
                            : Pg.dashboard;
                        return _page(p);
                      }),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// import 'package:flutter/material.dart';
// import 'package:get/get.dart';

// import '../controllers/app_controller.dart';
// import '../pages/calendar/calendar_page.dart';
// import '../pages/customers/customers_page.dart';
// import '../pages/dashboard/dashboard_page.dart';
// import '../pages/documents/documents_page.dart';
// import '../pages/invoices/invoices_page.dart';
// import '../pages/jobs/jobs_page.dart';
// import '../pages/messages/messages_page.dart';
// import '../pages/payments/payments_page.dart';
// import '../pages/quotes/quotes_page.dart';
// import '../pages/reports/reports_page.dart';
// import '../pages/requests/requests_page.dart';
// import '../pages/reviews/reviews_page.dart';
// import '../pages/settings/settings_page.dart';
// import '../pages/users/users_page.dart';
// import 'side_nav.dart';
// import 'top_bar.dart';

// class Shell extends StatelessWidget {
//   const Shell({super.key});
//   Widget _page(int i) {
//     switch (i) {
//       case 0:
//         return const DashboardPage();
//       case 1:
//         return const CustomersPage();
//       case 2:
//         return const RequestsPage();
//       case 3:
//         return const QuotesPage();
//       case 4:
//         return const JobsPage();
//       case 5:
//         return const CalendarPage();
//       case 6:
//         return const InvoicesPage();
//       case 7:
//         return const PaymentsPage();
//       case 8:
//         return const MessagesPage();
//       case 9:
//         return const DocumentsPage();
//       case 10:
//         return const ReviewsPage();
//       case 11:
//         return const ReportsPage();
//       case 12:
//         return const UsersPage();
//       default:
//         return const SettingsPage();
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final c = Get.find<AppController>();
//     return LayoutBuilder(
//       builder: (context, box) {
//         final w = box.maxWidth;
//         final mobile = w < 760;
//         final extended = w >= 1150;
//         return Scaffold(
//           drawer: mobile
//               ? const Drawer(
//                   shape: RoundedRectangleBorder(),
//                   child: SideNav(extended: true, inDrawer: true),
//                 )
//               : null,
//           body: Row(
//             children: [
//               if (!mobile) SideNav(extended: extended),
//               Expanded(
//                 child: Column(
//                   children: [
//                     TopBar(mobile: mobile),
//                     Expanded(child: Obx(() => _page(c.page.value))),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//         );
//       },
//     );
//   }
// }

// // import 'package:flutter/material.dart';
// // import 'package:get/get.dart';

// // import '../controllers/app_controller.dart';
// // import '../pages/calendar/calendar_page.dart';
// // import '../pages/customers/customers_page.dart';
// // import '../pages/dashboard/dashboard_page.dart';
// // import '../pages/documents/documents_page.dart';
// // import '../pages/invoices/invoices_page.dart';
// // import '../pages/jobs/jobs_page.dart';
// // import '../pages/messages/messages_page.dart';
// // import '../pages/payments/payments_page.dart';
// // import '../pages/quotes/quotes_page.dart';
// // import '../pages/reports/reports_page.dart';
// // import '../pages/requests/requests_page.dart';
// // import '../pages/reviews/reviews_page.dart';
// // import '../pages/settings/settings_page.dart';
// // import '../pages/users/users_page.dart';
// // import 'side_nav.dart';
// // import 'top_bar.dart';

// // /// Temporarily hidden pages. 8 = Messages, 10 = Reviews.
// // /// Set to `{}` to show them again.
// // const Set<int> kHiddenPages = {8, 10};

// // class Shell extends StatelessWidget {
// //   const Shell({super.key});

// //   Widget _page(int i) {
// //     // Safety net: a hidden page falls back to the Dashboard
// //     if (kHiddenPages.contains(i)) return const DashboardPage();

// //     switch (i) {
// //       case 0:
// //         return const DashboardPage();
// //       case 1:
// //         return const CustomersPage();
// //       case 2:
// //         return const RequestsPage();
// //       case 3:
// //         return const QuotesPage();
// //       case 4:
// //         return const JobsPage();
// //       case 5:
// //         return const CalendarPage();
// //       case 6:
// //         return const InvoicesPage();
// //       case 7:
// //         return const PaymentsPage();
// //       case 8:
// //         return const MessagesPage();
// //       case 9:
// //         return const DocumentsPage();
// //       case 10:
// //         return const ReviewsPage();
// //       case 11:
// //         return const ReportsPage();
// //       case 12:
// //         return const UsersPage();
// //       default:
// //         return const SettingsPage();
// //     }
// //   }

// //   @override
// //   Widget build(BuildContext context) {
// //     final c = Get.find<AppController>();
// //     return LayoutBuilder(
// //       builder: (context, box) {
// //         final w = box.maxWidth;
// //         final mobile = w < 760;
// //         final extended = w >= 1150;
// //         return Scaffold(
// //           drawer: mobile
// //               ? const Drawer(
// //                   shape: RoundedRectangleBorder(),
// //                   child: SideNav(extended: true, inDrawer: true),
// //                 )
// //               : null,
// //           body: Row(
// //             children: [
// //               if (!mobile) SideNav(extended: extended),
// //               Expanded(
// //                 child: Column(
// //                   children: [
// //                     TopBar(mobile: mobile),
// //                     Expanded(child: Obx(() => _page(c.page.value))),
// //                   ],
// //                 ),
// //               ),
// //             ],
// //           ),
// //         );
// //       },
// //     );
// //   }
// // }
