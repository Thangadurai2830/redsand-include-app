import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/services/contact_launcher.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../domain/entities/create_listing_params.dart';
import '../../domain/entities/seller_lead_entity.dart';
import '../bloc/seller_leads_bloc.dart';

enum _LeadsTab { all, active, closed }

class SellerLeadsPage extends StatefulWidget {
  const SellerLeadsPage({super.key});

  @override
  State<SellerLeadsPage> createState() => _SellerLeadsPageState();
}

class _SellerLeadsPageState extends State<SellerLeadsPage> {
  _LeadsTab _activeTab = _LeadsTab.all;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SellerLeadsBloc, SellerLeadsState>(
      listenWhen: (prev, curr) =>
          prev.message != curr.message && curr.message != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(state.message!),
            backgroundColor: AppColors.deepRoyalPurple,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          ),
        );
        context.read<SellerLeadsBloc>().add(const SellerLeadsMessageCleared());
      },
      builder: (context, state) {
        final isLoading =
            state.status == SellerLeadsStatus.loading && state.leads.isEmpty;
        final filtered = _filtered(state.leads, _activeTab);

        return Scaffold(
          backgroundColor: AppColors.lightGrayBg,
          appBar: _LeadsAppBar(
            activeTab: _activeTab,
            onTabChanged: (t) => setState(() => _activeTab = t),
          ),
          body: isLoading
              ? const Center(
                  child:
                      CircularProgressIndicator(color: AppColors.mainPurple))
              : RefreshIndicator(
                  color: AppColors.mainPurple,
                  onRefresh: () async {
                    context
                        .read<SellerLeadsBloc>()
                        .add(const SellerLeadsRefreshed());
                    await Future<void>.delayed(
                        const Duration(milliseconds: 350));
                  },
                  child: filtered.isEmpty
                      ? const _EmptyLeads()
                      : ListView.separated(
                          padding:
                              const EdgeInsets.fromLTRB(16, 20, 16, 48),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 14),
                          itemBuilder: (_, i) {
                            final lead = filtered[i];
                            return _LeadCard(
                              lead: lead,
                              isSubmitting: state.submittingLeadIds
                                  .contains(lead.id),
                              onCounterOffer: () =>
                                  _showCounterOfferSheet(context, lead),
                            );
                          },
                        ),
                ),
        );
      },
    );
  }

  static const _activeStatuses = {'NEW', 'CONTACTED', 'SITE_VISIT', 'NEGOTIATION'};
  static const _closedStatuses = {'CLOSED', 'LOST'};

  List<SellerLeadEntity> _filtered(
      List<SellerLeadEntity> leads, _LeadsTab tab) {
    return switch (tab) {
      _LeadsTab.all => leads,
      _LeadsTab.active => leads
          .where((l) => _activeStatuses.contains(l.status.toUpperCase()))
          .toList(),
      _LeadsTab.closed => leads
          .where((l) => _closedStatuses.contains(l.status.toUpperCase()))
          .toList(),
    };
  }

  void _showCounterOfferSheet(BuildContext context, SellerLeadEntity lead) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: context.read<SellerLeadsBloc>(),
        child: _CounterOfferSheet(lead: lead),
      ),
    );
  }
}

// ── App Bar ───────────────────────────────────────────────────────────────────

class _LeadsAppBar extends StatelessWidget implements PreferredSizeWidget {
  final _LeadsTab activeTab;
  final ValueChanged<_LeadsTab> onTabChanged;

  const _LeadsAppBar({
    required this.activeTab,
    required this.onTabChanged,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 56);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.deepRoyalPurple,
      foregroundColor: Colors.white,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      title: const Text(
        'Sales Leads',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
      ),
      actions: [
        BlocBuilder<SellerLeadsBloc, SellerLeadsState>(
          builder: (context, state) => IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: state.isLoading
                ? null
                : () => context
                    .read<SellerLeadsBloc>()
                    .add(const SellerLeadsRefreshed()),
          ),
        ),
        const SizedBox(width: 4),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: Container(
          color: AppColors.deepRoyalPurple,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(
            children: [
              _TabChip(
                label: 'All',
                icon: Icons.inbox_outlined,
                isActive: activeTab == _LeadsTab.all,
                onTap: () => onTabChanged(_LeadsTab.all),
              ),
              const SizedBox(width: 10),
              _TabChip(
                label: 'Active',
                icon: Icons.bolt_outlined,
                isActive: activeTab == _LeadsTab.active,
                onTap: () => onTabChanged(_LeadsTab.active),
              ),
              const SizedBox(width: 10),
              _TabChip(
                label: 'Closed',
                icon: Icons.check_circle_outline_rounded,
                isActive: activeTab == _LeadsTab.closed,
                onTap: () => onTabChanged(_LeadsTab.closed),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  const _TabChip({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color:
              isActive ? Colors.white : Colors.white.withOpacity(0.14),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isActive
                ? Colors.white
                : Colors.white.withOpacity(0.2),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: isActive
                  ? AppColors.deepRoyalPurple
                  : Colors.white,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isActive
                    ? AppColors.deepRoyalPurple
                    : Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Lead Card ─────────────────────────────────────────────────────────────────

class _LeadCard extends StatelessWidget {
  final SellerLeadEntity lead;
  final bool isSubmitting;
  final VoidCallback onCounterOffer;

  const _LeadCard({
    required this.lead,
    required this.isSubmitting,
    required this.onCounterOffer,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderGray),
        boxShadow: [
          BoxShadow(
            color: AppColors.deepRoyalPurple.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Coloured top accent bar ──────────────────────────────────
          Container(
            height: 4,
            decoration: BoxDecoration(
              gradient: _statusGradient(lead.status),
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20)),
            ),
          ),

          // ── Header ──────────────────────────────────────────────────
          Padding(
            padding:
                const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Row(
              children: [
                _Avatar(name: lead.buyerName),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lead.buyerName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDarkText,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(Icons.home_work_outlined,
                              size: 12,
                              color: AppColors.secondaryGrayText),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              lead.listingTitle,
                              style: const TextStyle(
                                color: AppColors.secondaryGrayText,
                                fontSize: 12,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                _StatusChip(status: lead.status),
              ],
            ),
          ),

          // ── Divider ─────────────────────────────────────────────────
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Divider(height: 1, color: AppColors.borderGray),
          ),

          // ── Offer highlight row ──────────────────────────────────────
          Padding(
            padding:
                const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                _OfferBadge(
                  label: 'Offer',
                  amount: '₹${_formatPrice(lead.offerAmount)}',
                  bgColor: AppColors.veryLightPurpleBg,
                  textColor: AppColors.deepRoyalPurple,
                  icon: Icons.currency_rupee_rounded,
                ),
                if (lead.counterOfferAmount != null) ...[
                  const SizedBox(width: 10),
                  const Icon(Icons.arrow_forward_rounded,
                      size: 14, color: AppColors.secondaryGrayText),
                  const SizedBox(width: 10),
                  _OfferBadge(
                    label: 'Counter',
                    amount:
                        '₹${_formatPrice(lead.counterOfferAmount!)}',
                    bgColor: AppColors.lightMint,
                    textColor: AppColors.mintGreen,
                    icon: Icons.compare_arrows_rounded,
                  ),
                ],
                const Spacer(),
                if (lead.createdAt != null)
                  Row(
                    children: [
                      const Icon(Icons.schedule_outlined,
                          size: 12,
                          color: AppColors.secondaryGrayText),
                      const SizedBox(width: 4),
                      Text(
                        _formatDate(lead.createdAt!),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.secondaryGrayText,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),

          // ── Phone not shared pill ────────────────────────────────────
          if (lead.buyerPhone.isEmpty)
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.borderGray,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.smartphone_outlined,
                            size: 12,
                            color: AppColors.secondaryGrayText),
                        SizedBox(width: 5),
                        Text(
                          'Not shared',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.secondaryGrayText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // ── Message bubble ───────────────────────────────────────────
          if (lead.message.isNotEmpty &&
              lead.message != 'No message shared')
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.softSkyBlue.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.cyanBlue.withOpacity(0.2)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.format_quote_rounded,
                        size: 16,
                        color: AppColors.cyanBlue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        lead.message,
                        style: const TextStyle(
                          color: AppColors.primaryDarkText,
                          height: 1.5,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // ── Action buttons ───────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: _ActionButton(
                    icon: Icons.call_rounded,
                    label: 'Call',
                    color: AppColors.mintGreen,
                    bgColor: AppColors.lightMint,
                    onTap: lead.buyerPhone.isNotEmpty
                        ? () => ContactLauncher.launchPhone(
                            lead.buyerPhone)
                        : () {},
                    disabled: lead.buyerPhone.isEmpty,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ActionButton(
                    icon: Icons.chat_bubble_outline_rounded,
                    label: 'WhatsApp',
                    color: const Color(0xFF25D366),
                    bgColor: const Color(0xFFE8FBF0),
                    onTap: lead.buyerPhone.isNotEmpty
                        ? () => ContactLauncher.launchWhatsApp(
                              lead.buyerPhone,
                              'Hi ${lead.buyerName}, regarding your interest in ${lead.listingTitle}.',
                            )
                        : () {},
                    disabled: lead.buyerPhone.isEmpty,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ActionButton(
                    icon: Icons.compare_arrows_rounded,
                    label: isSubmitting ? 'Sending…' : 'Counter',
                    color: AppColors.deepRoyalPurple,
                    bgColor: AppColors.veryLightPurpleBg,
                    onTap: isSubmitting ? () {} : onCounterOffer,
                    filled: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  LinearGradient _statusGradient(String status) {
    return switch (status.toUpperCase()) {
      'NEW' => const LinearGradient(
          colors: [AppColors.cyanBlue, AppColors.softLavender]),
      'CONTACTED' => const LinearGradient(
          colors: [AppColors.mainPurple, AppColors.softLavender]),
      'SITE_VISIT' => const LinearGradient(
          colors: [AppColors.mintGreen, AppColors.cyanBlue]),
      'NEGOTIATION' => const LinearGradient(
          colors: [AppColors.deepRoyalPurple, AppColors.mainPurple]),
      'CLOSED' => const LinearGradient(
          colors: [AppColors.mintGreen, AppColors.mintGreen]),
      'LOST' => LinearGradient(
          colors: [Colors.redAccent.shade100, Colors.redAccent]),
      // legacy values
      'OPEN' => const LinearGradient(
          colors: [AppColors.cyanBlue, AppColors.softLavender]),
      'ACCEPTED' => const LinearGradient(
          colors: [AppColors.mintGreen, AppColors.cyanBlue]),
      _ => const LinearGradient(
          colors: [AppColors.borderGray, AppColors.borderGray]),
    };
  }
}

// ── Offer Badge ───────────────────────────────────────────────────────────────

class _OfferBadge extends StatelessWidget {
  final String label;
  final String amount;
  final Color bgColor;
  final Color textColor;
  final IconData icon;

  const _OfferBadge({
    required this.label,
    required this.amount,
    required this.bgColor,
    required this.textColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: textColor.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            amount,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Counter Offer Sheet ───────────────────────────────────────────────────────

class _CounterOfferSheet extends StatefulWidget {
  final SellerLeadEntity lead;

  const _CounterOfferSheet({required this.lead});

  @override
  State<_CounterOfferSheet> createState() => _CounterOfferSheetState();
}

class _CounterOfferSheetState extends State<_CounterOfferSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();

  @override
  void dispose() {
    _amountCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final amount = double.parse(_amountCtrl.text.trim());
    context.read<SellerLeadsBloc>().add(
          SellerLeadsCounterOfferRequested(
            CounterOfferParams(
              leadId: widget.lead.id,
              amount: amount,
              message: _messageCtrl.text.trim().isEmpty
                  ? null
                  : _messageCtrl.text.trim(),
            ),
          ),
        );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: AppColors.borderGray,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Buyer summary strip
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.veryLightPurpleBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    _Avatar(name: widget.lead.buyerName, radius: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.lead.buyerName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryDarkText,
                            ),
                          ),
                          Text(
                            widget.lead.listingTitle,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.secondaryGrayText,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'Their offer',
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.secondaryGrayText,
                          ),
                        ),
                        Text(
                          '₹${_formatPrice(widget.lead.offerAmount)}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.deepRoyalPurple,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              const Text(
                'Send Counter Offer',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDarkText,
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _amountCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Counter offer amount (₹)',
                  filled: true,
                  fillColor: AppColors.lightGrayBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        const BorderSide(color: AppColors.borderGray),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        const BorderSide(color: AppColors.borderGray),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                        color: AppColors.mainPurple, width: 1.5),
                  ),
                  prefixIcon: const Icon(Icons.currency_rupee,
                      color: AppColors.mainPurple),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Amount is required';
                  }
                  if (double.tryParse(v.trim()) == null) {
                    return 'Enter a valid number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _messageCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Message (optional)',
                  filled: true,
                  fillColor: AppColors.lightGrayBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        const BorderSide(color: AppColors.borderGray),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        const BorderSide(color: AppColors.borderGray),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                        color: AppColors.mainPurple, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: AppColors.ctaGradient,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ElevatedButton(
                    onPressed: _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text(
                      'Submit Counter Offer',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Small Widgets ─────────────────────────────────────────────────────────────

class _EmptyLeads extends StatelessWidget {
  const _EmptyLeads();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 60),
        Container(
          width: 80,
          height: 80,
          margin: const EdgeInsets.symmetric(horizontal: 140),
          decoration: const BoxDecoration(
            color: AppColors.veryLightPurpleBg,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.groups_outlined,
              size: 40, color: AppColors.mainPurple),
        ),
        const SizedBox(height: 20),
        const Text(
          'No leads yet',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryDarkText,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'When buyers express interest in your listings,\nthey will appear here.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.secondaryGrayText,
            height: 1.6,
            fontSize: 14,
          ),
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  final String name;
  final double radius;

  const _Avatar({required this.name, this.radius = 22});

  @override
  Widget build(BuildContext context) {
    final initials = name.trim().isEmpty
        ? '?'
        : name
            .trim()
            .split(' ')
            .take(2)
            .map((s) => s[0])
            .join()
            .toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.veryLightPurpleBg,
      child: Text(
        initials,
        style: TextStyle(
          fontSize: radius * 0.6,
          fontWeight: FontWeight.w700,
          color: AppColors.mainPurple,
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;

  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (color, bg) = _chipColors(status);
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        _label(status),
        style: TextStyle(
            fontSize: 11, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }

  String _label(String s) {
    return switch (s.toUpperCase()) {
      'NEW' => 'New',
      'CONTACTED' => 'Contacted',
      'SITE_VISIT' => 'Site Visit',
      'NEGOTIATION' => 'Negotiation',
      'CLOSED' => 'Closed',
      'LOST' => 'Lost',
      // legacy
      'OPEN' => 'Open',
      'ACCEPTED' => 'Accepted',
      'COUNTER_OFFERED' || 'COUNTER-OFFERED' => 'Countered',
      _ => s.isEmpty ? '—' : s[0].toUpperCase() + s.substring(1).toLowerCase(),
    };
  }

  (Color, Color) _chipColors(String s) {
    return switch (s.toUpperCase()) {
      'NEW' => (AppColors.cyanBlue, AppColors.softSkyBlue),
      'CONTACTED' => (AppColors.mainPurple, AppColors.veryLightPurpleBg),
      'SITE_VISIT' => (AppColors.mintGreen, AppColors.lightMint),
      'NEGOTIATION' => (AppColors.deepRoyalPurple, AppColors.veryLightPurpleBg),
      'CLOSED' => (AppColors.mintGreen, AppColors.lightMint),
      'LOST' => (Colors.redAccent, const Color(0xFFFFEEEE)),
      // legacy
      'OPEN' => (AppColors.cyanBlue, AppColors.softSkyBlue),
      'ACCEPTED' => (AppColors.mintGreen, AppColors.lightMint),
      'COUNTER_OFFERED' || 'COUNTER-OFFERED' =>
        (AppColors.deepRoyalPurple, AppColors.veryLightPurpleBg),
      _ => (AppColors.secondaryGrayText, AppColors.lightGrayBg),
    };
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;
  final bool disabled;
  final bool filled;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.bgColor,
    required this.onTap,
    this.disabled = false,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor =
        disabled ? AppColors.secondaryGrayText : color;
    final effectiveBg = disabled ? AppColors.lightGrayBg : bgColor;

    return GestureDetector(
      onTap: disabled ? null : onTap,
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: effectiveBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: disabled
                ? AppColors.borderGray
                : effectiveColor.withOpacity(0.25),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 16,
                color: disabled
                    ? AppColors.secondaryGrayText
                    : effectiveColor),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: disabled
                    ? AppColors.secondaryGrayText
                    : effectiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

String _formatPrice(double price) {
  if (price >= 10000000) {
    return '${(price / 10000000).toStringAsFixed(1)}Cr';
  }
  if (price >= 100000) return '${(price / 100000).toStringAsFixed(1)}L';
  if (price >= 1000) return '${(price / 1000).toStringAsFixed(0)}K';
  return price.toStringAsFixed(0);
}

String _formatDate(DateTime dt) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
}
