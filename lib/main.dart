import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:convert';

// ========================================================
// CREDENCIAIS SUPABASE
// ========================================================
const _supabaseUrl     = 'https://kjxvrdzrvzeredicudux.supabase.co';
const _supabaseAnonKey = 'sb_publishable__INIpAT7PFSra4NP19-tnw_Tg4pqV-j';

final supabase = Supabase.instance.client;

// ========================================================
// TEMA DUPLO — ESCURO (padrão) E CLARO PARA CASAIS
// ========================================================

// Tema escuro — mesma identidade rosa/roxo, fundo escuro
class TDark {
  static const bg         = Color(0xFF0F0A14); // roxo muito escuro
  static const surface    = Color(0xFF1A1025); // roxo escuro
  static const surfaceAlt = Color(0xFF150D1E); // roxo médio-escuro
  static const border     = Color(0xFF2E1F42); // roxo sutil
  static const accent     = Color(0xFFE879A0); // rosa — igual ao claro
  static const txt        = Color(0xFFF5F0FF); // branco levemente lilás
  static const txtSec     = Color(0xFFB89EC8); // lilás médio
  static const txtMut     = Color(0xFF7A5C8A); // lilás escuro
  static const green      = Color(0xFF34D399);
  static const red        = Color(0xFFF87171);
  static const yellow     = Color(0xFFFCD34D);
  static const blue       = Color(0xFF818CF8); // índigo mais claro no escuro
  static const purple     = Color(0xFFA78BFA);
  static const orange     = Color(0xFFFB923C);
  static const pink       = Color(0xFFF472B6);
  // Cores do casal — mais brilhantes para contraste no escuro
  static const p1         = Color(0xFF818CF8); // índigo claro
  static const p2         = Color(0xFFF472B6); // rosa claro
  static const shared     = Color(0xFFA78BFA); // roxo claro
  static const gradStart  = Color(0xFFE879A0); // mesmo gradiente do claro
  static const gradEnd    = Color(0xFF8B5CF6);
}

// Tema claro casal (rosa/roxo)
class TLight {
  static const bg         = Color(0xFFFDF2F8);
  static const surface    = Color(0xFFFFFFFF);
  static const surfaceAlt = Color(0xFFF9F0F7);
  static const border     = Color(0xFFF3D4E8);
  static const accent     = Color(0xFFE879A0); // rosa
  static const txt        = Color(0xFF1E1033);
  static const txtSec     = Color(0xFF6B4C7A);
  static const txtMut     = Color(0xFF9E7BB0);
  static const green      = Color(0xFF10B981);
  static const red        = Color(0xFFEF4444);
  static const yellow     = Color(0xFFF59E0B);
  static const blue       = Color(0xFF6366F1);
  static const purple     = Color(0xFF8B5CF6);
  static const orange     = Color(0xFFF97316);
  static const pink       = Color(0xFFEC4899);
  static const p1         = Color(0xFF6366F1);
  static const p2         = Color(0xFFEC4899);
  static const shared     = Color(0xFF8B5CF6);
  static const gradStart  = Color(0xFFEC4899);
  static const gradEnd    = Color(0xFF8B5CF6);
}

// Provider do tema — false = escuro, true = claro casal
final themeProvider = NotifierProvider<ThemeNotifier, bool>(ThemeNotifier.new);
class ThemeNotifier extends Notifier<bool> {
  @override
  bool build() => true; // claro (casal) por padrão
  void toggle() => state = !state;
  void setLight() => state = true;
  void setDark()  => state = false;
}

// Classe T dinâmica — lida com ambos os temas em runtime
class T {
  static bool _light = false;
  static void apply(bool light) => _light = light;

  static Color get bg         => _light ? TLight.bg         : TDark.bg;
  static Color get surface    => _light ? TLight.surface    : TDark.surface;
  static Color get surfaceAlt => _light ? TLight.surfaceAlt : TDark.surfaceAlt;
  static Color get border     => _light ? TLight.border     : TDark.border;
  static Color get accent     => _light ? TLight.accent     : TDark.accent;
  static Color get gold       => _light ? TLight.accent     : TDark.accent; // alias
  static Color get txt        => _light ? TLight.txt        : TDark.txt;
  static Color get txtSec     => _light ? TLight.txtSec     : TDark.txtSec;
  static Color get txtMut     => _light ? TLight.txtMut     : TDark.txtMut;
  static Color get green      => _light ? TLight.green      : TDark.green;
  static Color get red        => _light ? TLight.red        : TDark.red;
  static Color get yellow     => _light ? TLight.yellow     : TDark.yellow;
  static Color get blue       => _light ? TLight.blue       : TDark.blue;
  static Color get purple     => _light ? TLight.purple     : TDark.purple;
  static Color get orange     => _light ? TLight.orange     : TDark.orange;
  static Color get pink       => _light ? TLight.pink       : TDark.pink;
  static Color get p1         => _light ? TLight.p1         : TDark.p1;
  static Color get p2         => _light ? TLight.p2         : TDark.p2;
  static Color get shared     => _light ? TLight.shared     : TDark.shared;
  static Color get gradStart  => _light ? TLight.gradStart : TDark.gradStart;
  static Color get gradEnd    => _light ? TLight.gradEnd   : TDark.gradEnd;
}

// ========================================================
// MODELS
// ========================================================
class Transacao {
  final String id;
  final String desc, cat, data, tipo, conta;
  final double valor;
  final String pessoa; // 'pessoa1' | 'pessoa2' | 'compartilhado'
  final String? casalId;

  Transacao({
    required this.id,
    required this.desc,
    required this.cat,
    required this.valor,
    required this.data,
    required this.tipo,
    required this.conta,
    this.pessoa = 'compartilhado',
    this.casalId,
  });

  bool get isReceita => tipo == 'receita';

  factory Transacao.fromMap(Map<String, dynamic> m) => Transacao(
    id:     m['id'].toString(),
    desc:   m['descricao'] ?? '',
    cat:    m['categoria'] ?? 'Outros',
    valor:  (m['valor'] as num).toDouble(),
    data:   m['data'].toString(),
    tipo:   m['tipo'] ?? 'despesa',
    conta:  m['conta'] ?? '',
    pessoa: m['pessoa'] ?? 'compartilhado',
    casalId: m['casal_id'],
  );

  Map<String, dynamic> toMap({String? casalIdParam}) => {
    'user_id':   supabase.auth.currentUser!.id,
    'descricao': desc,
    'categoria': cat,
    'valor':     valor,
    'tipo':      tipo,
    'conta':     conta,
    'data':      data,
    'pessoa':    pessoa,
    ...?casalIdParam == null ? null : {'casal_id': casalIdParam},
  };

  Map<String, dynamic> toMapGuest() => {
    'id': id, 'descricao': desc, 'categoria': cat,
    'valor': valor, 'tipo': tipo, 'conta': conta,
    'data': data, 'pessoa': pessoa,
  };
}

class Lembrete {
  final String id;
  final String nome, vencimento;
  final double valor;
  String status;
  final IconData icone;
  final String iconeStr;
  final String pessoa;
  final String? casalId;

  Lembrete({
    required this.id,
    required this.nome,
    required this.valor,
    required this.vencimento,
    required this.status,
    required this.icone,
    required this.iconeStr,
    this.pessoa = 'compartilhado',
    this.casalId,
  });

  Color get cor => status == 'pago' ? T.green : status == 'vencido' ? T.red : T.yellow;
  String get label => status == 'pago' ? 'Pago' : status == 'vencido' ? 'Vencido' : 'Pendente';

  factory Lembrete.fromMap(Map<String, dynamic> m) {
    final icStr = m['icone'] as String? ?? 'notifications';
    return Lembrete(
      id:         m['id'].toString(),
      nome:       m['nome'] ?? '',
      valor:      (m['valor'] as num).toDouble(),
      vencimento: m['vencimento'].toString(),
      status:     m['status'] ?? 'pendente',
      icone:      Lembrete._iconeFromString(icStr),
      iconeStr:   icStr,
      pessoa:     m['pessoa'] ?? 'compartilhado',
      casalId:    m['casal_id'],
    );
  }

  Map<String, dynamic> toMap({String? casalIdParam}) => {
    'user_id':    supabase.auth.currentUser!.id,
    'nome':       nome,
    'valor':      valor,
    'vencimento': vencimento,
    'status':     status,
    'icone':      iconeStr,
    'pessoa':     pessoa,
    ...?casalIdParam == null ? null : {'casal_id': casalIdParam},
  };

  Map<String, dynamic> toMapGuest() => {
    'id': id, 'nome': nome, 'valor': valor,
    'vencimento': vencimento, 'status': status,
    'icone': iconeStr, 'pessoa': pessoa,
  };

  static IconData _iconeFromString(String? s) {
    switch (s) {
      case 'credit_card':  return Icons.credit_card;
      case 'home':         return Icons.home_outlined;
      case 'wifi':         return Icons.wifi;
      case 'car':          return Icons.directions_car_outlined;
      case 'health':       return Icons.favorite_outline;
      case 'description':  return Icons.description_outlined;
      case 'school':       return Icons.school_outlined;
      case 'phone':        return Icons.phone_outlined;
      default:             return Icons.notifications_outlined;
    }
  }
}

class Conta {
  final String id;
  final String nome, tipo;
  final double saldo;
  final Color cor;
  final double? limite;
  final String pessoa;
  final String? casalId;

  const Conta({
    required this.id,
    required this.nome,
    required this.tipo,
    required this.saldo,
    required this.cor,
    this.limite,
    this.pessoa = 'compartilhado',
    this.casalId,
  });

  factory Conta.fromMap(Map<String, dynamic> m) => Conta(
    id:     m['id'].toString(),
    nome:   m['nome'] ?? '',
    tipo:   m['tipo'] ?? '',
    saldo:  (m['saldo'] as num).toDouble(),
    cor:    _parseColor(m['cor']),
    limite: m['limite'] != null ? (m['limite'] as num).toDouble() : null,
    pessoa: m['pessoa'] ?? 'compartilhado',
    casalId: m['casal_id'],
  );

  Map<String, dynamic> toMap({String? casalIdParam}) => {
    'user_id': supabase.auth.currentUser!.id,
    'nome':    nome,
    'tipo':    tipo,
    'saldo':   saldo,
    'cor':     '#${cor.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}',
    'pessoa':  pessoa,
    if (limite != null) 'limite': limite,
    ...?casalIdParam == null ? null : {'casal_id': casalIdParam},
  };

  Map<String, dynamic> toMapGuest() {
    final hexStr = '#${cor.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
    return {
      'id': id, 'nome': nome, 'tipo': tipo, 'saldo': saldo,
      'cor': hexStr, 'pessoa': pessoa,
      if (limite != null) 'limite': limite,
    };
  }

  static Color _parseColor(dynamic raw) {
    if (raw == null) return T.accent;
    final s = raw.toString().replaceFirst('#', '');
    final hex = s.length == 6 ? 'FF$s' : s;
    return Color(int.tryParse(hex, radix: 16) ?? 0xFFD4A847);
  }
}

class Orcamento {
  final String id;
  final String categoria, mes;
  final double limite;
  double gasto;
  final String pessoa;
  final String? casalId;

  Orcamento({
    required this.id,
    required this.categoria,
    required this.mes,
    required this.limite,
    this.gasto = 0,
    this.pessoa = 'compartilhado',
    this.casalId,
  });

  factory Orcamento.fromMap(Map<String, dynamic> m) => Orcamento(
    id:        m['id'].toString(),
    categoria: m['categoria'] ?? '',
    mes:       m['mes'] ?? '',
    limite:    (m['limite'] as num).toDouble(),
    gasto:     (m['gasto'] as num? ?? 0).toDouble(),
    pessoa:    m['pessoa'] ?? 'compartilhado',
    casalId:   m['casal_id'],
  );

  Map<String, dynamic> toMap({String? casalIdParam}) => {
    'user_id':   supabase.auth.currentUser!.id,
    'categoria': categoria,
    'mes':       mes,
    'limite':    limite,
    'pessoa':    pessoa,
    ...?casalIdParam == null ? null : {'casal_id': casalIdParam},
  };

  Map<String, dynamic> toMapGuest() => {
    'id': id, 'categoria': categoria, 'mes': mes,
    'limite': limite, 'gasto': gasto, 'pessoa': pessoa,
  };
}

class Meta {
  final String id;
  final String nome, status, icone, cor;
  final String? descricao, prazo;
  final double valorAlvo, valorAtual;
  final String pessoa;
  final String? casalId;

  Meta({
    required this.id,
    required this.nome,
    required this.valorAlvo,
    required this.valorAtual,
    required this.status,
    required this.icone,
    required this.cor,
    this.descricao,
    this.prazo,
    this.pessoa = 'compartilhado',
    this.casalId,
  });

  double get progresso => valorAlvo > 0 ? (valorAtual / valorAlvo).clamp(0.0, 1.0) : 0.0;
  double get percentual => progresso * 100;
  bool get concluida => status == 'concluida';
  bool get cancelada => status == 'cancelada';

  Color get corColor {
    final s = cor.replaceFirst('#', '');
    final hex = s.length == 6 ? 'FF$s' : s;
    return Color(int.tryParse(hex, radix: 16) ?? 0xFFD4A847);
  }

  factory Meta.fromMap(Map<String, dynamic> m) => Meta(
    id:         m['id'].toString(),
    nome:       m['nome'] ?? '',
    descricao:  m['descricao'],
    valorAlvo:  (m['valor_alvo'] as num).toDouble(),
    valorAtual: (m['valor_atual'] as num? ?? 0).toDouble(),
    prazo:      m['prazo']?.toString(),
    icone:      m['icone'] ?? 'star',
    cor:        m['cor'] ?? '#D4A847',
    status:     m['status'] ?? 'em_andamento',
    pessoa:     m['pessoa'] ?? 'compartilhado',
    casalId:    m['casal_id'],
  );

  Map<String, dynamic> toMap({String? casalIdParam}) => {
    'user_id':     supabase.auth.currentUser!.id,
    'nome':        nome,
    'descricao':   descricao,
    'valor_alvo':  valorAlvo,
    'valor_atual': valorAtual,
    'prazo':       prazo,
    'icone':       icone,
    'cor':         cor,
    'status':      status,
    'pessoa':      pessoa,
    ...?casalIdParam == null ? null : {'casal_id': casalIdParam},
  };

  Map<String, dynamic> toMapGuest() => {
    'id': id, 'nome': nome, 'descricao': descricao,
    'valor_alvo': valorAlvo, 'valor_atual': valorAtual,
    'prazo': prazo, 'icone': icone, 'cor': cor,
    'status': status, 'pessoa': pessoa,
  };
}

class CatInfo {
  final Color cor;
  final IconData icon;
  const CatInfo(this.cor, this.icon);
}

// Informações do casal
class CasalInfo {
  final String? nome1, nome2;
  CasalInfo({this.nome1, this.nome2});
  bool get temParceiro => nome2 != null && nome2!.isNotEmpty;
  String pessoaLabel(String pessoa, String nomeUsuario) {
    if (pessoa == 'pessoa1') return nome1 ?? nomeUsuario;
    if (pessoa == 'pessoa2') return nome2 ?? 'Parceiro(a)';
    return 'Compartilhado';
  }
}

// Provider do casal
final casalProvider = NotifierProvider<CasalNotifier, CasalInfo>(CasalNotifier.new);
class CasalNotifier extends Notifier<CasalInfo> {
  bool _carregando = false;
  bool _loadParceiroSolicitado = false;
  String? _lastUid;
  String? _nomeParceiroCache;

  @override
  CasalInfo build() {
    final user = supabase.auth.currentUser;
    if (user == null) return CasalInfo(nome1: null, nome2: null);

    // Se o usuário mudou (logout/login ou troca de conta), reseta flags
    // para permitir novo carregamento do parceiro.
    if (_lastUid != user.id) {
      _lastUid = user.id;
      _carregando = false;
      _loadParceiroSolicitado = false;
      _nomeParceiroCache = null;
    }

    final meta  = user.userMetadata;
    final nome1 = meta?['display_name'] as String?;
    // O vínculo de casal deve refletir a tabela `casais`, não apenas metadata local.
    // Carrega parceiro apenas uma vez. Importante: não agendar microtask a cada rebuild,
    // senão uma sequência de rebuilds (ex.: ao inserir transação) pode enfileirar milhares
    // de microtasks e causar loop/StackOverflow.
    if (!_loadParceiroSolicitado) {
      _loadParceiroSolicitado = true;
      Future.microtask(() async {
        await _carregarParceiro();
      });
    }
    return CasalInfo(nome1: nome1, nome2: _nomeParceiroCache);
  }

  Future<void> _carregarParceiro() async {
    if (_carregando) return;
    _carregando = true;
    try {
      final uid = supabase.auth.currentUser?.id;
      if (uid == null) return;
      final meta      = supabase.auth.currentUser?.userMetadata;
      final nomeAtual = meta?['display_name'] as String?;

      final res = await supabase
          .from('casais')
          .select('id, user1_id, user2_id, nome1, nome2')
          .or('user1_id.eq.$uid,user2_id.eq.$uid')
          .maybeSingle();
      if (res == null) {
        _nomeParceiroCache = null;
        Future.microtask(() {
          state = CasalInfo(nome1: nomeAtual, nome2: null);
        });
        return;
      }

      final souUser1 = res['user1_id'] == uid;

      if (souUser1) {
        // Atualiza nome1 no banco se necessário (sem atualizar state — evita loop)
        final nome1NoBanco = res['nome1'] as String?;
        if (nomeAtual != null && nomeAtual.isNotEmpty &&
            (nome1NoBanco == null || nome1NoBanco != nomeAtual)) {
          await supabase.from('casais')
              .update({'nome1': nomeAtual})
              .eq('id', res['id']);
        }
        String? partnerName = res['nome2'] as String?;
        if (partnerName == null || partnerName.isEmpty) {
          partnerName = meta?['partner_name'] as String?;
        }
        if (partnerName != null && partnerName.isNotEmpty) {
          _nomeParceiroCache = partnerName;
          // Mantém metadata consistente para permitir guards no Splash/Login
          if ((meta?['partner_name'] as String?)?.trim() != partnerName.trim()) {
            await supabase.auth.updateUser(
              UserAttributes(data: {'partner_name': partnerName}),
            );
          }
          Future.microtask(() {
            state = CasalInfo(nome1: nomeAtual, nome2: partnerName);
          });
        }
      } else {
        // Sou user2 — parceiro é user1
        String? partnerName = res['nome1'] as String?;
        if (partnerName == null || partnerName.isEmpty) {
          partnerName = meta?['partner_name'] as String?;
        }
        if (partnerName != null && partnerName.isNotEmpty) {
          _nomeParceiroCache = partnerName;
          await supabase.auth.updateUser(
            UserAttributes(data: {'partner_name': partnerName}),
          );
          Future.microtask(() {
            state = CasalInfo(nome1: nomeAtual, nome2: partnerName);
          });
        }
      }
    } catch (_) {
    } finally {
      _carregando = false;
    }
  }

  void setPartnerName(String nome) =>
      state = CasalInfo(nome1: state.nome1, nome2: _nomeParceiroCache = nome);

  void update(String? n1, String? n2) =>
      state = CasalInfo(nome1: n1, nome2: _nomeParceiroCache = n2);

  Future<void> recarregar() => _carregarParceiro();
}

// DADOS ESTÁTICOS
// ========================================================
final Map<String, CatInfo> cats = {
    'Compras':     CatInfo(T.accent,   Icons.shopping_bag_outlined),
  'Serviços':    CatInfo(T.blue,   Icons.build_outlined),
  'Alimentação': CatInfo(T.green,  Icons.restaurant_outlined),
  'Saúde':       CatInfo(T.red,    Icons.favorite_outline),
  'Lazer':       CatInfo(T.purple, Icons.music_note_outlined),
  'Transporte':  CatInfo(T.orange, Icons.directions_car_outlined),
  'Outros':      CatInfo(T.txtSec, Icons.more_horiz),
};

const historicoSaldo = [
  {'mes': 'Out', 'saldo': 0.0}, {'mes': 'Nov', 'saldo': 0.0},
  {'mes': 'Dez', 'saldo': 0.0}, {'mes': 'Jan', 'saldo': 0.0},
  {'mes': 'Fev', 'saldo': 0.0}, {'mes': 'Mar', 'saldo': 0.0},
];

const _tiposIcone = [
  {'label': 'Notificação', 'value': 'notifications'},
  {'label': 'Cartão',      'value': 'credit_card'},
  {'label': 'Casa',        'value': 'home'},
  {'label': 'Internet',    'value': 'wifi'},
  {'label': 'Carro',       'value': 'car'},
  {'label': 'Saúde',       'value': 'health'},
  {'label': 'Documento',   'value': 'description'},
  {'label': 'Escola',      'value': 'school'},
  {'label': 'Telefone',    'value': 'phone'},
];

const _tiposConta = [
  'Conta Corrente', 'Conta Poupança', 'Cartão de Crédito',
  'Carteira', 'Investimento', 'Outro',
];

const _coresConta = [
  {'label': 'Dourado',  'hex': '#D4A847'},
  {'label': 'Verde',    'hex': '#34D399'},
  {'label': 'Azul',     'hex': '#60A5FA'},
  {'label': 'Roxo',     'hex': '#A78BFA'},
  {'label': 'Laranja',  'hex': '#FB923C'},
  {'label': 'Rosa',     'hex': '#F472B6'},
  {'label': 'Vermelho', 'hex': '#F87171'},
  {'label': 'Ciano',    'hex': '#22D3EE'},
];

const _coresMeta = [
  {'label': 'Dourado',  'hex': '#D4A847'},
  {'label': 'Verde',    'hex': '#34D399'},
  {'label': 'Azul',     'hex': '#60A5FA'},
  {'label': 'Roxo',     'hex': '#A78BFA'},
  {'label': 'Laranja',  'hex': '#FB923C'},
  {'label': 'Rosa',     'hex': '#F472B6'},
  {'label': 'Vermelho', 'hex': '#F87171'},
  {'label': 'Ciano',    'hex': '#22D3EE'},
];

const _iconesMeta = [
  {'label': 'Estrela',    'value': 'star'},
  {'label': 'Casa',       'value': 'home'},
  {'label': 'Carro',      'value': 'car'},
  {'label': 'Viagem',     'value': 'travel'},
  {'label': 'Educação',   'value': 'school'},
  {'label': 'Saúde',      'value': 'health'},
  {'label': 'Tecnologia', 'value': 'devices'},
  {'label': 'Poupança',   'value': 'savings'},
  {'label': 'Presente',   'value': 'gift'},
  {'label': 'Outro',      'value': 'other'},
];



class SupabaseService {
  final _db = Supabase.instance.client;
  String get _uid => _db.auth.currentUser!.id;
  String? _cachedCasalId;
  String? _cachedCasalIdForUid;

  void clearSessionCache() {
    _cachedCasalId = null;
    _cachedCasalIdForUid = null;
  }

  Future<String?> _getCasalId() async {
    final uid = _uid;
    if (_cachedCasalIdForUid != uid) {
      _cachedCasalId = null;
      _cachedCasalIdForUid = uid;
    }
    if (_cachedCasalId != null) return _cachedCasalId;
    try {
      final byUser1 = await _db
          .from('casais')
          .select('id')
          .eq('user1_id', uid)
          .limit(1);
      if (byUser1.isNotEmpty) {
        _cachedCasalId = byUser1.first['id'] as String?;
        return _cachedCasalId;
      }

      final byUser2 = await _db
          .from('casais')
          .select('id')
          .eq('user2_id', uid)
          .limit(1);
      if (byUser2.isNotEmpty) {
        _cachedCasalId = byUser2.first['id'] as String?;
        return _cachedCasalId;
      }

      // Fallback para usuários que já têm registros com casal_id preenchido.
      final fallback = await _db
          .from('transacoes')
          .select('casal_id')
          .eq('user_id', uid)
          .not('casal_id', 'is', null)
          .limit(1);
      if (fallback.isNotEmpty) {
        _cachedCasalId = fallback.first['casal_id'] as String?;
      }
    } catch (_) {}
    return _cachedCasalId;
  }

  Future<String?> _getPartnerUid() async {
    try {
      final uid = _uid;
      final casal = await _db
          .from('casais')
          .select('user1_id, user2_id')
          .or('user1_id.eq.$uid,user2_id.eq.$uid')
          .maybeSingle();
      if (casal == null) return null;
      final u1 = casal['user1_id'] as String?;
      final u2 = casal['user2_id'] as String?;
      if (u1 == uid) return u2;
      if (u2 == uid) return u1;
    } catch (_) {}
    return null;
  }

  // --- TRANSAÇÕES ---
  Future<List<Transacao>> fetchTransacoes() async {
    try {
      final uid = _uid;
      final casalId = await _getCasalId();

      final ownData = await _db
          .from('transacoes')
          .select()
          .eq('user_id', uid)
          .order('data', ascending: false);

      final byId = <String, Transacao>{
        for (final row in ownData)
          row['id'].toString(): Transacao.fromMap(row),
      };

      if (casalId != null) {
        final casalData = await _db
            .from('transacoes')
            .select()
            .eq('casal_id', casalId)
            .order('data', ascending: false);
        for (final row in casalData) {
          byId[row['id'].toString()] = Transacao.fromMap(row);
        }
      }

      final partnerUid = await _getPartnerUid();
      if (partnerUid != null) {
        final sharedFromPartner = await _db
            .from('transacoes')
            .select()
            .eq('user_id', partnerUid)
            .eq('pessoa', 'compartilhado')
            .order('data', ascending: false);
        for (final row in sharedFromPartner) {
          byId[row['id'].toString()] = Transacao.fromMap(row);
        }
      }

      final all = byId.values.toList()
        ..sort((a, b) {
          final da = DateTime.tryParse(a.data) ?? DateTime.fromMillisecondsSinceEpoch(0);
          final db = DateTime.tryParse(b.data) ?? DateTime.fromMillisecondsSinceEpoch(0);
          return db.compareTo(da);
        });
      return all;
    } catch (e) {
      throw Exception('Erro ao buscar transações: $e');
    }
  }

  Future<Transacao> inserirTransacao(Transacao t) async {
    try {
      final casalId = await _getCasalId();
      final row = await _db
          .from('transacoes')
          .insert(t.toMap(casalIdParam: casalId))
          .select()
          .single();
      return Transacao.fromMap(row);
    } catch (e) {
      throw Exception('Erro ao inserir transação: $e');
    }
  }

  // --- LEMBRETES ---
  Future<List<Lembrete>> fetchLembretes() async {
    try {
      final uid     = _uid;
      final casalId = await _getCasalId();
      final partner = await _getPartnerUid();

      final ownData = await _db
          .from('lembretes')
          .select()
          .eq('user_id', uid)
          .order('vencimento');

      final byId = <String, Map<String, dynamic>>{
        for (final row in ownData) row['id'].toString(): Map<String, dynamic>.from(row as Map),
      };

      if (casalId != null) {
        final casalData = await _db
            .from('lembretes')
            .select()
            .eq('casal_id', casalId)
            .order('vencimento');
        for (final row in casalData) {
          byId[row['id'].toString()] = Map<String, dynamic>.from(row as Map);
        }
      }

      if (partner != null) {
        final sharedData = await _db
            .from('lembretes')
            .select()
            .eq('user_id', partner)
            .eq('pessoa', 'compartilhado')
            .order('vencimento');
        for (final row in sharedData) {
          byId[row['id'].toString()] = Map<String, dynamic>.from(row as Map);
        }
      }

      final sorted = byId.values.toList()
        ..sort((a, b) => (a['vencimento'] as String).compareTo(b['vencimento'] as String));
      return sorted.map(Lembrete.fromMap).toList();
    } catch (e) {
      throw Exception('Erro ao buscar lembretes: $e');
    }
  }

  Future<void> inserirLembrete(Lembrete l) async {
    try {
      final casalId = await _getCasalId();
      await _db.from('lembretes').insert(l.toMap(casalIdParam: casalId));
    } catch (e) {
      throw Exception('Erro ao inserir lembrete: $e');
    }
  }

  Future<void> atualizarLembrete(Lembrete l) async {
    try {
      await _db.from('lembretes').update({
        'nome':       l.nome,
        'valor':      l.valor,
        'vencimento': l.vencimento,
        'status':     l.status,
        'icone':      l.iconeStr,
        'pessoa':     l.pessoa,
      }).eq('id', l.id);
    } catch (e) {
      throw Exception('Erro ao atualizar lembrete: $e');
    }
  }

  Future<void> atualizarStatusLembrete(String id, String status) async {
    try {
      await _db.from('lembretes').update({'status': status}).eq('id', id);
    } catch (e) {
      throw Exception('Erro ao atualizar lembrete: $e');
    }
  }

  Future<void> deletarLembrete(String id) async {
    try {
      await _db.from('lembretes').delete().eq('id', id);
    } catch (e) {
      throw Exception('Erro ao deletar lembrete: $e');
    }
  }

  // --- CONTAS ---
  Future<List<Conta>> fetchContas() async {
    try {
      final uid     = _uid;
      final casalId = await _getCasalId();
      final partner = await _getPartnerUid();

      final ownData = await _db
          .from('contas')
          .select()
          .eq('user_id', uid);

      final byId = <String, Map<String, dynamic>>{
        for (final row in ownData) row['id'].toString(): Map<String, dynamic>.from(row as Map),
      };

      if (casalId != null) {
        final casalData = await _db
            .from('contas')
            .select()
            .eq('casal_id', casalId);
        for (final row in casalData) {
          byId[row['id'].toString()] = Map<String, dynamic>.from(row as Map);
        }
      }

      if (partner != null) {
        final sharedData = await _db
            .from('contas')
            .select()
            .eq('user_id', partner)
            .eq('pessoa', 'compartilhado');
        for (final row in sharedData) {
          byId[row['id'].toString()] = Map<String, dynamic>.from(row as Map);
        }
      }

      return byId.values.map(Conta.fromMap).toList();
    } catch (e) {
      throw Exception('Erro ao buscar contas: $e');
    }
  }

  Future<void> inserirConta(Conta c) async {
    try {
      final casalId = await _getCasalId();
      await _db.from('contas').insert(c.toMap(casalIdParam: casalId));
    } catch (e) {
      throw Exception('Erro ao inserir conta: $e');
    }
  }

  Future<void> atualizarConta(Conta c) async {
    try {
      await _db.from('contas').update(c.toMap()).eq('id', c.id);
    } catch (e) {
      throw Exception('Erro ao atualizar conta: $e');
    }
  }

  Future<void> atualizarSaldoConta(String contaNome, double delta) async {
    try {
      final uid     = _uid;
      final casalId = await _getCasalId();
      final filter  = casalId != null
          ? 'user_id.eq.$uid,casal_id.eq.$casalId'
          : 'user_id.eq.$uid';
      final rows = await _db
          .from('contas')
          .select('id, saldo')
          .eq('nome', contaNome)
          .or(filter);
      if (rows.isEmpty) return;
      final row        = rows.first;
      final contaId    = row['id'] as String;
      final saldoAtual = (row['saldo'] as num).toDouble();
      await _db
          .from('contas')
          .update({'saldo': saldoAtual + delta})
          .eq('id', contaId);
    } catch (_) {
      // Falha silenciosa: a transação já foi salva, não deve ser desfeita por isso.
    }
  }

  Future<void> deletarConta(String id) async {
    try {
      await _db.from('contas').delete().eq('id', id);
    } catch (e) {
      throw Exception('Erro ao deletar conta: $e');
    }
  }

  // --- ORÇAMENTOS ---
  Future<List<Orcamento>> fetchOrcamentos(String mes) async {
    try {
      final uid     = _uid;
      final casalId = await _getCasalId();
      final partner = await _getPartnerUid();

      final ownData = await _db
          .from('orcamentos')
          .select()
          .eq('user_id', uid)
          .eq('mes', mes);

      final byId = <String, Map<String, dynamic>>{
        for (final row in ownData) row['id'].toString(): Map<String, dynamic>.from(row as Map),
      };

      if (casalId != null) {
        final casalData = await _db
            .from('orcamentos')
            .select()
            .eq('casal_id', casalId)
            .eq('mes', mes);
        for (final row in casalData) {
          byId[row['id'].toString()] = Map<String, dynamic>.from(row as Map);
        }
      }

      if (partner != null) {
        final sharedData = await _db
            .from('orcamentos')
            .select()
            .eq('user_id', partner)
            .eq('pessoa', 'compartilhado')
            .eq('mes', mes);
        for (final row in sharedData) {
          byId[row['id'].toString()] = Map<String, dynamic>.from(row as Map);
        }
      }

      return byId.values.map(Orcamento.fromMap).toList();
    } catch (e) {
      throw Exception('Erro ao buscar orçamentos: $e');
    }
  }

  Future<void> inserirOrcamento(Orcamento o) async {
    try {
      final casalId = await _getCasalId();
      await _db.from('orcamentos').insert(o.toMap(casalIdParam: casalId));
    } catch (e) {
      throw Exception('Erro ao inserir orçamento: $e');
    }
  }

  Future<void> atualizarOrcamento(Orcamento o) async {
    try {
      await _db.from('orcamentos').update({
        'categoria': o.categoria,
        'mes':       o.mes,
        'limite':    o.limite,
        'pessoa':    o.pessoa,
      }).eq('id', o.id);
    } catch (e) {
      throw Exception('Erro ao atualizar orçamento: $e');
    }
  }

  Future<void> deletarOrcamento(String id) async {
    try {
      await _db.from('orcamentos').delete().eq('id', id);
    } catch (e) {
      throw Exception('Erro ao deletar orçamento: $e');
    }
  }

  // --- METAS ---
  Future<List<Meta>> fetchMetas() async {
    try {
      final uid     = _uid;
      final casalId = await _getCasalId();
      final partner = await _getPartnerUid();

      final ownData = await _db
          .from('metas')
          .select()
          .eq('user_id', uid)
          .order('created_at', ascending: false);

      final byId = <String, Map<String, dynamic>>{
        for (final row in ownData) row['id'].toString(): Map<String, dynamic>.from(row as Map),
      };

      if (casalId != null) {
        final casalData = await _db
            .from('metas')
            .select()
            .eq('casal_id', casalId)
            .order('created_at', ascending: false);
        for (final row in casalData) {
          byId[row['id'].toString()] = Map<String, dynamic>.from(row as Map);
        }
      }

      if (partner != null) {
        final sharedData = await _db
            .from('metas')
            .select()
            .eq('user_id', partner)
            .eq('pessoa', 'compartilhado')
            .order('created_at', ascending: false);
        for (final row in sharedData) {
          byId[row['id'].toString()] = Map<String, dynamic>.from(row as Map);
        }
      }

      final sorted = byId.values.toList()
        ..sort((a, b) {
          final da = DateTime.tryParse(a['created_at']?.toString() ?? '') ?? DateTime(0);
          final db = DateTime.tryParse(b['created_at']?.toString() ?? '') ?? DateTime(0);
          return db.compareTo(da);
        });
      return sorted.map(Meta.fromMap).toList();
    } catch (e) {
      throw Exception('Erro ao buscar metas: $e');
    }
  }

  Future<void> inserirMeta(Meta m) async {
    try {
      final casalId = await _getCasalId();
      await _db.from('metas').insert(m.toMap(casalIdParam: casalId));
    } catch (e) {
      throw Exception('Erro ao inserir meta: $e');
    }
  }

  Future<void> atualizarMeta(Meta m) async {
    try {
      await _db.from('metas').update(m.toMap()).eq('id', m.id);
    } catch (e) {
      throw Exception('Erro ao atualizar meta: $e');
    }
  }

  Future<void> deletarMeta(String id) async {
    try {
      await _db.from('metas').delete().eq('id', id);
    } catch (e) {
      throw Exception('Erro ao deletar meta: $e');
    }
  }
}


final _svc = SupabaseService();

// Transações
final txsProvider = AsyncNotifierProvider<TransacoesNotifier, List<Transacao>>(() {
  return TransacoesNotifier();
});

class TransacoesNotifier extends AsyncNotifier<List<Transacao>> {
  RealtimeChannel? _txChannel;
  Timer? _txPollTimer;
  String? _txChannelUid;

  void _disposeRealtime() {
    final ch = _txChannel;
    if (ch != null) {
      supabase.removeChannel(ch);
    }
    _txPollTimer?.cancel();
    _txPollTimer = null;
    _txChannel = null;
    _txChannelUid = null;
  }

  Future<void> _silentRefresh() async {
    try {
      final latest = await _svc.fetchTransacoes();
      state = AsyncValue.data(latest);
    } catch (_) {
      // Mantém estado atual em caso de falha temporária de rede.
    }
  }

  @override
  Future<List<Transacao>> build() {
    final uid = supabase.auth.currentUser?.id;
    if (_txChannelUid != uid) {
      _disposeRealtime();
    }

    if (_txChannel == null && uid != null) {
      _txChannel = supabase
          .channel('txs-realtime-$uid')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'transacoes',
            callback: (_) {
              unawaited(_silentRefresh());
            },
          )
          .subscribe();

      // Fallback: algumas sessões perdem eventos realtime; polling leve mantém sincronizado.
      _txPollTimer = Timer.periodic(const Duration(seconds: 60), (_) {
        unawaited(_silentRefresh());
      });

      _txChannelUid = uid;

      ref.onDispose(() {
        _disposeRealtime();
      });
    }

    return _svc.fetchTransacoes();
  }

  Future<void> adicionar(Transacao t) async {
    final saved = await _svc.inserirTransacao(t);
    state = AsyncValue.data([saved, ...state.requireValue]);
  }

  Future<void> recarregar() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _svc.fetchTransacoes());
  }
}

// Lembretes
final lembretesProvider = AsyncNotifierProvider<LembretesNotifier, List<Lembrete>>(() {
  return LembretesNotifier();
});

class LembretesNotifier extends AsyncNotifier<List<Lembrete>> {
  @override
  Future<List<Lembrete>> build() => _svc.fetchLembretes();

  Future<void> adicionar(Lembrete l) async {
    await _svc.inserirLembrete(l);
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _svc.fetchLembretes());
  }

  Future<void> atualizar(Lembrete l) async {
    await _svc.atualizarLembrete(l);
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _svc.fetchLembretes());
  }

  Future<void> marcarPago(String id) async {
    await _svc.atualizarStatusLembrete(id, 'pago');
    state = AsyncValue.data(
      state.requireValue.map((l) {
        if (l.id == id) {
          return Lembrete(
            id: l.id, nome: l.nome, valor: l.valor, vencimento: l.vencimento,
            status: 'pago', icone: l.icone, iconeStr: l.iconeStr,
            pessoa: l.pessoa, casalId: l.casalId,
          );
        }
        return l;
      }).toList(),
    );
  }

  Future<void> deletar(String id) async {
    await _svc.deletarLembrete(id);
    state = AsyncValue.data(
      state.requireValue.where((l) => l.id != id).toList(),
    );
  }
}

// Contas
final contasProvider = AsyncNotifierProvider<ContasNotifier, List<Conta>>(() {
  return ContasNotifier();
});

class ContasNotifier extends AsyncNotifier<List<Conta>> {
  @override
  Future<List<Conta>> build() => _svc.fetchContas();

  Future<void> adicionar(Conta c) async {
    await _svc.inserirConta(c);
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _svc.fetchContas());
  }

  Future<void> atualizar(Conta c) async {
    await _svc.atualizarConta(c);
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _svc.fetchContas());
  }

  /// Aplica delta (+receita / -despesa) localmente para refletir o saldo
  /// imediatamente na UI sem aguardar um novo fetch ao banco.
  void aplicarDeltaLocal(String contaNome, double delta) {
    final current = state.whenOrNull(data: (l) => l);
    if (current == null) return;
    state = AsyncValue.data(
      current.map((c) {
        if (c.nome == contaNome) {
          return Conta(
            id:      c.id,
            nome:    c.nome,
            tipo:    c.tipo,
            saldo:   c.saldo + delta,
            cor:     c.cor,
            limite:  c.limite,
            pessoa:  c.pessoa,
            casalId: c.casalId,
          );
        }
        return c;
      }).toList(),
    );
  }

  Future<void> deletar(String id) async {
    await _svc.deletarConta(id);
    state = AsyncValue.data(
      state.requireValue.where((c) => c.id != id).toList(),
    );
  }
}

// Orçamentos
final orcMesProvider = NotifierProvider<OrcMesNotifier, String>(OrcMesNotifier.new);

class OrcMesNotifier extends Notifier<String> {
  @override
  String build() => DateFormat('yyyy-MM').format(DateTime.now());
  void set(String mes) => state = mes;
}

final orcamentosProvider = AsyncNotifierProvider<OrcamentosNotifier, List<Orcamento>>(() {
  return OrcamentosNotifier();
});

class OrcamentosNotifier extends AsyncNotifier<List<Orcamento>> {
  @override
  Future<List<Orcamento>> build() {
    final mes = ref.watch(orcMesProvider);
    return _svc.fetchOrcamentos(mes);
  }

  Future<void> adicionar(Orcamento o) async {
    await _svc.inserirOrcamento(o);
    // Invalida o estado para forçar rebuild via build()
    ref.invalidateSelf();
    await future;
  }

  Future<void> atualizar(Orcamento o) async {
    await _svc.atualizarOrcamento(o);
    ref.invalidateSelf();
    await future;
  }

  Future<void> deletar(String id) async {
    await _svc.deletarOrcamento(id);
    state = AsyncValue.data(
      state.requireValue.where((o) => o.id != id).toList(),
    );
  }
}

// Metas
final metasProvider = AsyncNotifierProvider<MetasNotifier, List<Meta>>(() {
  return MetasNotifier();
});

class MetasNotifier extends AsyncNotifier<List<Meta>> {
  @override
  Future<List<Meta>> build() => _svc.fetchMetas();

  Future<void> adicionar(Meta m) async {
    await _svc.inserirMeta(m);
    ref.invalidateSelf();
    await future;
  }

  Future<void> atualizar(Meta m) async {
    await _svc.atualizarMeta(m);
    ref.invalidateSelf();
    await future;
  }

  Future<void> deletar(String id) async {
    await _svc.deletarMeta(id);
    state = AsyncValue.data(
      state.requireValue.where((m) => m.id != id).toList(),
    );
  }
}



class GuestService {
  // ── Listas em memória (carregadas do disco no init) ──
  static final List<Transacao> txs       = [];
  static final List<Lembrete>  lembretes  = [];
  static final List<Conta>     contas     = [];
  static final List<Orcamento> orcamentos = [];
  static final List<Meta>      metas      = [];
  static String nomeConvidado = 'Convidado';

  static const _kTxs       = 'guest_txs';
  static const _kLembretes = 'guest_lembretes';
  static const _kContas    = 'guest_contas';
  static const _kOrc       = 'guest_orcamentos';
  static const _kMetas     = 'guest_metas';
  static const _kNome      = 'guest_nome';

  // ── Carrega tudo do disco ──
  static Future<void> carregar() async {
    final prefs = await SharedPreferences.getInstance();
    nomeConvidado = prefs.getString(_kNome) ?? 'Convidado';

    txs.clear();
    for (final s in prefs.getStringList(_kTxs) ?? []) {
      try { txs.add(Transacao.fromMap(jsonDecode(s) as Map<String,dynamic>)); } catch (_) {}
    }
    lembretes.clear();
    for (final s in prefs.getStringList(_kLembretes) ?? []) {
      try { lembretes.add(Lembrete.fromMap(jsonDecode(s) as Map<String,dynamic>)); } catch (_) {}
    }
    contas.clear();
    for (final s in prefs.getStringList(_kContas) ?? []) {
      try { contas.add(Conta.fromMap(jsonDecode(s) as Map<String,dynamic>)); } catch (_) {}
    }
    orcamentos.clear();
    for (final s in prefs.getStringList(_kOrc) ?? []) {
      try { orcamentos.add(Orcamento.fromMap(jsonDecode(s) as Map<String,dynamic>)); } catch (_) {}
    }
    metas.clear();
    for (final s in prefs.getStringList(_kMetas) ?? []) {
      try { metas.add(Meta.fromMap(jsonDecode(s) as Map<String,dynamic>)); } catch (_) {}
    }
  }

  // ── Salva cada lista no disco ──
  static Future<void> _salvarTxs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kTxs, txs.map((t) => jsonEncode(t.toMapGuest())).toList());
  }
  static Future<void> _salvarLembretes() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kLembretes, lembretes.map((l) => jsonEncode(l.toMapGuest())).toList());
  }
  static Future<void> _salvarContas() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kContas, contas.map((c) => jsonEncode(c.toMapGuest())).toList());
  }
  static Future<void> _salvarOrc() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kOrc, orcamentos.map((o) => jsonEncode(o.toMapGuest())).toList());
  }
  static Future<void> _salvarMetas() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kMetas, metas.map((m) => jsonEncode(m.toMapGuest())).toList());
  }
  static Future<void> salvarNome(String nome) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kNome, nome);
  }

  // ── Limpa tudo (logout convidado) ──
  static Future<void> limpar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kTxs);
    await prefs.remove(_kLembretes);
    await prefs.remove(_kContas);
    await prefs.remove(_kOrc);
    await prefs.remove(_kMetas);
    await prefs.remove(_kNome);
    txs.clear(); lembretes.clear(); contas.clear();
    orcamentos.clear(); metas.clear();
    nomeConvidado = 'Convidado';
  }

  // ── TRANSAÇÕES ──
  static void inserirTransacao(Transacao t) {
    txs.insert(0, t);
    _salvarTxs();
    // Atualiza o saldo da conta vinculada localmente.
    final idx = contas.indexWhere((c) => c.nome == t.conta);
    if (idx >= 0) {
      final c     = contas[idx];
      final delta = t.isReceita ? t.valor.abs() : -t.valor.abs();
      contas[idx] = Conta(
        id:      c.id,
        nome:    c.nome,
        tipo:    c.tipo,
        saldo:   c.saldo + delta,
        cor:     c.cor,
        limite:  c.limite,
        pessoa:  c.pessoa,
        casalId: c.casalId,
      );
      _salvarContas();
    }
  }

  // ── LEMBRETES ──
  static List<Lembrete> fetchLembretes() => List.from(lembretes);
  static void inserirLembrete(Lembrete l) { lembretes.add(l); _salvarLembretes(); }
  static void atualizarLembrete(Lembrete l) {
    final i = lembretes.indexWhere((x) => x.id == l.id);
    if (i >= 0) { lembretes[i] = l; _salvarLembretes(); }
  }
  static void marcarPago(String id) {
    final i = lembretes.indexWhere((l) => l.id == id);
    if (i >= 0) {
      final l = lembretes[i];
      lembretes[i] = Lembrete(
        id: l.id, nome: l.nome, valor: l.valor, vencimento: l.vencimento,
        status: 'pago', icone: l.icone, iconeStr: l.iconeStr,
        pessoa: l.pessoa, casalId: l.casalId,
      );
      _salvarLembretes();
    }
  }
  static void deletarLembrete(String id) { lembretes.removeWhere((l) => l.id == id); _salvarLembretes(); }

  // ── CONTAS ──
  static List<Conta> fetchContas() => List.from(contas);
  static void inserirConta(Conta c) { contas.add(c); _salvarContas(); }
  static void atualizarConta(Conta c) {
    final i = contas.indexWhere((x) => x.id == c.id);
    if (i >= 0) { contas[i] = c; _salvarContas(); }
  }
  static void deletarConta(String id) { contas.removeWhere((c) => c.id == id); _salvarContas(); }

  // ── ORÇAMENTOS ──
  static List<Orcamento> fetchOrcamentos() => List.from(orcamentos);
  static void inserirOrcamento(Orcamento o) { orcamentos.add(o); _salvarOrc(); }
  static void atualizarOrcamento(Orcamento o) {
    final i = orcamentos.indexWhere((x) => x.id == o.id);
    if (i >= 0) { orcamentos[i] = o; _salvarOrc(); }
  }
  static void deletarOrcamento(String id) { orcamentos.removeWhere((o) => o.id == id); _salvarOrc(); }

  // ── METAS ──
  static List<Meta> fetchMetas() => List.from(metas);
  static void inserirMeta(Meta m) { metas.insert(0, m); _salvarMetas(); }
  static void atualizarMeta(Meta m) {
    final i = metas.indexWhere((x) => x.id == m.id);
    if (i >= 0) { metas[i] = m; _salvarMetas(); }
  }
  static void deletarMeta(String id) { metas.removeWhere((m) => m.id == id); _salvarMetas(); }
}

// ========================================================
// TELA DE NOME (boas-vindas)
// ========================================================
class NomeScreen extends StatefulWidget {
  final bool isGuest;
  final String? userId;
  const NomeScreen({super.key, required this.isGuest, this.userId});
  @override
  State<NomeScreen> createState() => _NomeScreenState();
}

class _NomeScreenState extends State<NomeScreen> {
  final _nome = TextEditingController();
  String? _erro;

  Future<void> _continuar(BuildContext context) async {
    final n = _nome.text.trim();
    if (n.isEmpty) {
      setState(() => _erro = 'Digite um nome para continuar.');
      return;
    }
    if (widget.isGuest) {
      GuestService.nomeConvidado = n;
      GuestService.salvarNome(n);
      // Garante que modo convidado não "herde" a sessão/casal do usuário logado.
      try { await supabase.auth.signOut(); } catch (_) {}
    } else {
      try {
        await supabase.auth.updateUser(
          UserAttributes(data: {'display_name': n}),
        );
        final uid = supabase.auth.currentUser!.id;
        // Salva na tabela perfis para ser lido pelo parceiro
        await supabase.from('perfis').upsert({
          'user_id': uid,
          'nome':    n,
        }, onConflict: 'user_id');
        // Atualiza nome1 no casal se já existir
        await supabase
            .from('casais')
            .update({'nome1': n})
            .eq('user1_id', uid);
      } catch (_) {}
    }
    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => widget.isGuest
            ? HomeScreen(nomeUsuario: n, isGuest: true)
            : CasalSetupScreen(nomeUsuario: n),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: T.bg,
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Consumer(builder: (ctx, ref, _) {
              ref.watch(themeProvider);
              return FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('❤️ Couple Finance',
                    style: GoogleFonts.playfairDisplay(
                        color: T.accent, fontSize: 32, fontWeight: FontWeight.w700)),
              );
            }),
            const SizedBox(height: 32),
            Text('Como vamos te chamar?',
                style: GoogleFonts.playfairDisplay(
                    color: T.txt, fontSize: 22, fontWeight: FontWeight.w700),
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              widget.isGuest
                  ? 'Você está no modo convidado.\nSeus dados ficam só neste dispositivo.'
                  : 'Esse nome vai aparecer no seu dashboard.',
              style: TextStyle(color: T.txtMut, fontSize: 12, height: 1.6),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            FinCard(
              child: Column(children: [
                TextField(
                  controller: _nome,
                  autofocus: true,
                  style: TextStyle(color: T.txt, fontSize: 15),
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    hintText: 'Ex: João, Ana...',
                    hintStyle: TextStyle(color: T.txtMut, fontSize: 13),
                    prefixIcon: Icon(Icons.person_outline, color: T.txtMut, size: 18),
                    filled: true, fillColor: T.bg,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: T.border)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: T.border)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: T.accent)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  ),
                  onSubmitted: (_) => _continuar(context),
                ),
                if (_erro != null) ...[
                  const SizedBox(height: 10),
                  _ErrBox(_erro!),
                ],
                const SizedBox(height: 16),
                _GoldFullBtn('Continuar', () => _continuar(context)),
              ]),
            ),
            if (widget.isGuest) ...[
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Text('← Voltar ao login',
                    style: TextStyle(color: T.txtMut, fontSize: 12, decoration: TextDecoration.underline)),
              ),
            ],
          ]),
        ),
      ),
    ),
  );

  @override
  void dispose() { _nome.dispose(); super.dispose(); }
}

// ========================================================
// HELPERS
// ========================================================
final _brl = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
String brl(double v) => _brl.format(v);

String mesLabel(String mes) {
  try {
    final dt = DateFormat('yyyy-MM').parse(mes);
    return DateFormat('MMMM yyyy', 'pt_BR').format(dt);
  } catch (_) {
    return mes;
  }
}

InputDecoration finDeco(String label, {IconData? icon, Widget? suffix}) => InputDecoration(
  labelText: label,
  labelStyle: TextStyle(fontSize: 12, color: T.txtMut),
  prefixIcon: icon != null ? Icon(icon, color: T.txtMut, size: 16) : null,
  suffixIcon: suffix,
  filled: true, fillColor: T.bg,
  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: T.border)),
  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: T.border)),
  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: T.accent)),
  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
);

// ========================================================
// WIDGETS COMPARTILHADOS
// ========================================================
class FinCard extends StatelessWidget {
  final Widget child;
  final Color? topColor, leftColor;
  final EdgeInsets? padding;
  const FinCard({super.key, required this.child, this.topColor, this.leftColor, this.padding});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(14),
    child: Container(
      decoration: BoxDecoration(
        color: T.surface,
        border: Border(
          top:    topColor  != null ? BorderSide(color: topColor!,  width: 3) : BorderSide.none,
          left:   leftColor != null ? BorderSide(color: leftColor!, width: 3) : BorderSide.none,
          right:  BorderSide(color: T.border),
          bottom: BorderSide(color: T.border),
        ),
      ),
      child: Padding(padding: padding ?? const EdgeInsets.all(14), child: child),
    ),
  );
}

class Bdg extends StatelessWidget {
  final String label;
  final Color color;
  const Bdg(this.label, this.color, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
    child: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700)),
  );
}

class CIcon extends StatelessWidget {
  final Color color;
  final IconData icon;
  final double size;
  const CIcon(this.color, this.icon, {super.key, this.size = 13});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(7),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(9)),
    child: Icon(icon, color: color, size: size),
  );
}

class FinBar extends StatelessWidget {
  final double perc;
  const FinBar(this.perc, {super.key});
  Color get _c => perc > 90 ? T.red : perc > 70 ? T.yellow : T.green;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(99),
    child: LinearProgressIndicator(
      value: (perc / 100).clamp(0.0, 1.0),
      backgroundColor: T.border,
      valueColor: AlwaysStoppedAnimation(_c),
      minHeight: 5,
    ),
  );
}

class SecTitle extends StatelessWidget {
  final String title;
  final String? sub;
  const SecTitle(this.title, {super.key, this.sub});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title,
          style: GoogleFonts.playfairDisplay(
              fontSize: 22, fontWeight: FontWeight.w700, color: T.txt),
          overflow: TextOverflow.ellipsis),
      if (sub != null)
        Text(sub!, style: TextStyle(fontSize: 11, color: T.txtMut)),
    ]),
  );
}

class GoldBtn extends ConsumerWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const GoldBtn(this.label, this.icon, this.onTap, {super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bg = T.gradStart;
    final fg = Colors.white;
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 13),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        elevation: 0,
      ),
    );
  }
}

class _GoldFullBtn extends ConsumerWidget {
  final String label;
  final VoidCallback onTap;
  final bool loading;
  const _GoldFullBtn(this.label, this.onTap, {this.loading = false});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: loading ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: T.gradStart,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 13),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          elevation: 0,
        ),
        child: loading
            ? const SizedBox(width: 16, height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
      ),
    );
  }
}

class _ErrBox extends StatelessWidget {
  final String msg;
  const _ErrBox(this.msg);
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: T.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8),
      border: Border.all(color: T.red.withValues(alpha: 0.3)),
    ),
    child: Text(msg, style: TextStyle(color: T.red, fontSize: 11)),
  );
}

Future<bool> usuarioTemCasalCompleto(String uid) async {
  try {
    final rows = await supabase
        .from('casais')
        .select('user1_id, user2_id')
        .or('user1_id.eq.$uid,user2_id.eq.$uid');

    for (final row in rows) {
      final user1 = row['user1_id'] as String?;
      final user2 = row['user2_id'] as String?;
      if (user1 != null && user2 != null && user1 != user2) {
        return true;
      }
    }
  } catch (_) {}
  return false;
}


// ========================================================
// SPLASH SCREEN
// ========================================================
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});
  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _mainController;
  late AnimationController _heartController;
  late AnimationController _graphController;

  late Animation<double> _logoScale;
  late Animation<double> _textOpacity;
  late Animation<double> _heartScale;
  late Animation<double> _graphAnimation;

  @override
  void initState() {
    super.initState();

    _mainController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _heartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _graphController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );

    _logoScale = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: Curves.easeOutBack,
      ),
    );

    _textOpacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.4, 1),
      ),
    );

    _heartScale = Tween<double>(begin: 0.9, end: 1.2).animate(
      CurvedAnimation(
        parent: _heartController,
        curve: Curves.easeInOut,
      ),
    );

    _graphAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _graphController,
        curve: Curves.easeOut,
      ),
    );

    _startAnimation();
  }

  void _startAnimation() async {
    await _mainController.forward();
    await Future.delayed(const Duration(milliseconds: 200));
    _graphController.forward();
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    await _navegar();
  }

  static const String _kOnboardingVisto = 'onboarding_visto';

  Future<void> _navegar() async {
    final session = supabase.auth.currentSession;
    final prefs = await SharedPreferences.getInstance();
    final onboardingVisto = prefs.getBool(_kOnboardingVisto) ?? false;

    Widget destino;

    // Mostra onboarding apenas na primeira vez que o app abre neste dispositivo.
    if (!onboardingVisto) {
      await prefs.setBool(_kOnboardingVisto, true);
      destino = const OnboardingScreen();
    } else if (session == null) {
      destino = const LoginScreen();
    } else {
      final nome = session.user.userMetadata?['display_name'] as String?;
      if (nome == null || nome.trim().isEmpty) {
        destino = NomeScreen(isGuest: false, userId: session.user.id);
      } else {
        final temCasal = await usuarioTemCasalCompleto(session.user.id);
        if (!mounted) return;
        destino = temCasal
            ? HomeScreen(nomeUsuario: nome, isGuest: false)
            : CasalSetupScreen(nomeUsuario: nome);
      }
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (ctx, a1, a2) => destino,
        transitionDuration: const Duration(milliseconds: 500),
        transitionsBuilder: (ctx2, anim, a2, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _mainController.dispose();
    _heartController.dispose();
    _graphController.dispose();
    super.dispose();
  }

  Widget _buildGraph() {
    return AnimatedBuilder(
      animation: _graphAnimation,
      builder: (context, child) {
        final value = _graphAnimation.value;
        return SizedBox(
          width: 120,
          height: 60,
          child: CustomPaint(
            painter: GraphPainter(value),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: TLight.bg,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ScaleTransition(
              scale: _logoScale,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [T.gradStart, T.gradEnd],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: T.gradStart.withValues(alpha: 0.35),
                      blurRadius: 40,
                      spreadRadius: 5,
                    )
                  ],
                ),
                child: Center(
                  child: ScaleTransition(
                    scale: _heartScale,
                    child: const Icon(
                      Icons.favorite,
                      color: Colors.white,
                      size: 50,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 30),
            FadeTransition(
              opacity: _textOpacity,
              child: const Text(
                'FinanceCouple',
                style: TextStyle(
                  fontSize: 28,
                  color: TLight.txt,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            const SizedBox(height: 10),
            FadeTransition(
              opacity: _textOpacity,
              child: const Text(
                'Finanças inteligentes para casais',
                style: TextStyle(
                  color: TLight.txtSec,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(height: 40),
            _buildGraph(),
          ],
        ),
      ),
    );
  }
}

class GraphPainter extends CustomPainter {
  final double progress;
  GraphPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = T.border
      ..strokeWidth = 1;

    final axis = Paint()
      ..color = T.txtMut
      ..strokeWidth = 1.5;

    final line = Paint()
      ..color = T.accent
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Plano cartesiano simples (grade leve)
    const steps = 4;
    for (var i = 1; i <= steps; i++) {
      final y = size.height * (i / (steps + 1));
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    for (var i = 1; i <= steps; i++) {
      final x = size.width * (i / (steps + 1));
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }

    // Eixos
    canvas.drawLine(Offset(0, size.height), Offset(size.width, size.height), axis);
    canvas.drawLine(Offset(0, 0), Offset(0, size.height), axis);

    // Linha do gráfico
    final path = Path();
    path.moveTo(0, size.height);
    path.lineTo(size.width * 0.3 * progress, size.height * 0.7);
    path.lineTo(size.width * 0.6 * progress, size.height * 0.5);
    path.lineTo(size.width * progress, size.height * 0.2);
    canvas.drawPath(path, line);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ========================================================
// ONBOARDING SCREEN
// ========================================================
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingState();
}

class _OnboardingState extends ConsumerState<OnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _pageCtrl = PageController();
  int _page = 0;

  // Animações por página
  late List<AnimationController> _ctrls;
  late List<Animation<double>> _fades;
  late List<Animation<Offset>> _slides;

  final List<_OnboardItem> _items = [
    _OnboardItem(
      gradStart: T.gradStart,
      gradEnd:   T.gradEnd,
      icon:      Icons.favorite,
      emoji:     '❤️',
      titulo:    'Finanças do Casal',
      subtitulo: 'Gerencie o dinheiro juntos em tempo real. Cada um no seu celular, tudo sincronizado.',
    ),
    _OnboardItem(
      gradStart: Color(0xFF6366F1),
      gradEnd:   Color(0xFF8B5CF6),
      icon:      Icons.swap_vert,
      emoji:     '💸',
      titulo:    'Transações Compartilhadas',
      subtitulo: 'Registre gastos de cada pessoa ou compartilhados. Saiba exatamente quem gastou o quê.',
    ),
    _OnboardItem(
      gradStart: Color(0xFF10B981),
      gradEnd:   Color(0xFF059669),
      icon:      Icons.flag_outlined,
      emoji:     '🎯',
      titulo:    'Metas Financeiras',
      subtitulo: 'Criem objetivos juntos — viagem, carro, reserva de emergência. Acompanhem o progresso.',
    ),
    _OnboardItem(
      gradStart: Color(0xFFF59E0B),
      gradEnd:   Color(0xFFEF4444),
      icon:      Icons.notifications_outlined,
      emoji:     '🔔',
      titulo:    'Lembretes de Contas',
      subtitulo: 'Nunca mais esqueçam uma conta. Recebam avisos de vencimento antes que vire dívida.',
    ),
    _OnboardItem(
      gradStart: Color(0xFFEC4899),
      gradEnd:   Color(0xFFA78BFA),
      icon:      Icons.track_changes_outlined,
      emoji:     '📊',
      titulo:    'Orçamento Inteligente',
      subtitulo: 'Defina limites por categoria e veja em tempo real quanto já gastaram. Sem surpresas no fim do mês.',
    ),
    _OnboardItem(
      gradStart: Color(0xFF0EA5E9),
      gradEnd:   Color(0xFF6366F1),
      icon:      Icons.account_balance_wallet_outlined,
      emoji:     '💳',
      titulo:    'Todas as Contas',
      subtitulo: 'Carteiras, cartões, contas bancárias. Veja o saldo total do casal em um único painel.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _ctrls = List.generate(_items.length, (_) =>
        AnimationController(vsync: this, duration: const Duration(milliseconds: 600)));
    _fades = _ctrls.map((c) =>
        CurvedAnimation(parent: c, curve: Curves.easeIn)).toList();
    _slides = _ctrls.map((c) =>
        Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(
            CurvedAnimation(parent: c, curve: Curves.easeOut))).toList();
    _ctrls[0].forward();
  }

  void _onPage(int p) {
    setState(() => _page = p);
    _ctrls[p].reset();
    _ctrls[p].forward();
  }

  void _irParaLogin() {
    // Sempre vai para LoginScreen — ela cuida do redirecionamento correto
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (ctx, a1, a2) => const LoginScreen(),
        transitionDuration: const Duration(milliseconds: 500),
        transitionsBuilder: (ctx2, anim, a2, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    for (final c in _ctrls) { c.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLight = ref.watch(themeProvider);
    T.apply(isLight);
    
    return Scaffold(
      backgroundColor: T.bg,
      body: SafeArea(
        child: Column(children: [
          // ── Botão pular ──
          Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.only(top: 12, right: 16),
              child: TextButton(
                onPressed: _irParaLogin,
                child: Text('Pular',
                    style: TextStyle(color: T.txtMut, fontSize: 13)),
              ),
            ),
          ),

          // ── Cards scrolláveis ──
          Expanded(
            child: PageView.builder(
              controller: _pageCtrl,
              onPageChanged: _onPage,
              itemCount: _items.length,
              itemBuilder: (_, i) {
                final it = _items[i];
                return FadeTransition(
                  opacity: _fades[i],
                  child: SlideTransition(
                    position: _slides[i],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Card principal
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(32),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [it.gradStart, it.gradEnd],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(28),
                              boxShadow: [
                                BoxShadow(
                                  color: it.gradStart.withValues(alpha: 0.4),
                                  blurRadius: 32,
                                  offset: const Offset(0, 12),
                                ),
                              ],
                            ),
                            child: Column(children: [
                              Text(it.emoji,
                                  style: const TextStyle(fontSize: 56)),
                              const SizedBox(height: 16),
                              Text(it.titulo,
                                  style: GoogleFonts.playfairDisplay(
                                      color: Colors.white,
                                      fontSize: 26,
                                      fontWeight: FontWeight.w700),
                                  textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              Text(it.subtitulo,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      height: 1.6),
                                  textAlign: TextAlign.center),
                            ]),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // ── Indicadores de página ──
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_items.length, (i) {
                final active = i == _page;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? T.accent : T.border,
                    borderRadius: BorderRadius.circular(99),
                  ),
                );
              }),
            ),
          ),

          // ── Botão principal ──
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _page < _items.length - 1
                    ? () => _pageCtrl.nextPage(
                          duration: const Duration(milliseconds: 400),
                          curve: Curves.easeInOut,
                        )
                    : _irParaLogin,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _items[_page].gradStart,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: Text(
                  _page < _items.length - 1 ? 'Próximo →' : 'Começar agora ❤️',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 16),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _OnboardItem {
  final Color gradStart, gradEnd;
  final IconData icon;
  final String emoji, titulo, subtitulo;
  const _OnboardItem({
    required this.gradStart,
    required this.gradEnd,
    required this.icon,
    required this.emoji,
    required this.titulo,
    required this.subtitulo,
  });
}

// ========================================================
// LOGIN SCREEN
// ========================================================
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginState();
}

class _LoginState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _senha = TextEditingController();
  bool _loading = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    // Se já tem sessão ativa, redireciona para home imediatamente
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final session = supabase.auth.currentSession;
      if (session != null) {
        final nome = session.user.userMetadata?['display_name'] as String?;
        if (nome != null && nome.trim().isNotEmpty) {
          final temCasal = await usuarioTemCasalCompleto(session.user.id);
          if (!mounted) return;
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => temCasal
                  ? HomeScreen(nomeUsuario: nome, isGuest: false)
                  : CasalSetupScreen(nomeUsuario: nome),
            ),
          );
        } else {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => NomeScreen(isGuest: false, userId: session.user.id),
            ),
          );
        }
      }
    });
  }

  bool _validar() {
    final email = _email.text.trim();
    final senha = _senha.text;
    if (email.isEmpty || senha.isEmpty) {
      setState(() => _erro = 'Preencha e-mail e senha.');
      return false;
    }
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _erro = 'E-mail inválido.');
      return false;
    }
    if (senha.length < 6) {
      setState(() => _erro = 'A senha deve ter pelo menos 6 caracteres.');
      return false;
    }
    return true;
  }

  Future<void> _entrar() async {
    if (!_validar()) return;
    setState(() { _loading = true; _erro = null; });
    try {
      final response = await supabase.auth.signInWithPassword(
        email: _email.text.trim(), password: _senha.text,
      );
      if (response.session != null && mounted) {
        final nome = response.user?.userMetadata?['display_name'] as String?;
        if (nome != null && nome.trim().isNotEmpty) {
          final temCasal = await usuarioTemCasalCompleto(response.user!.id);
          if (!mounted) return;
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => temCasal
                  ? HomeScreen(nomeUsuario: nome, isGuest: false)
                  : CasalSetupScreen(nomeUsuario: nome),
            ),
            (route) => false,
          );
        } else {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => NomeScreen(isGuest: false, userId: response.user!.id)),
            (route) => false,
          );
        }
      }
    } on AuthException catch (e) {
      setState(() => _erro = e.message);
    } catch (_) {
      setState(() => _erro = 'Erro inesperado. Tente novamente.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cadastrar() async {
    if (!_validar()) return;
    setState(() { _loading = true; _erro = null; });
    try {
      final response = await supabase.auth.signUp(
        email: _email.text.trim(), password: _senha.text,
      );
      if (!mounted) return;
      if (response.session != null) {
        // Email confirmation desativado — sessão criada imediatamente
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => NomeScreen(isGuest: false, userId: response.user!.id),
          ),
          (route) => false,
        );
      } else {
        // Email confirmation ativado — pede para confirmar
        setState(() => _erro = 'Verifique seu e-mail para confirmar o cadastro.');
      }
    } on AuthException catch (e) {
      setState(() => _erro = e.message);
    } catch (_) {
      setState(() => _erro = 'Erro inesperado. Tente novamente.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLight = ref.watch(themeProvider);
    T.apply(isLight);

    return Scaffold(
      backgroundColor: T.bg,
      // Botão de troca de tema no canto superior direito
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: SafeArea(
          child: Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Material(
                color: T.surface,
                borderRadius: BorderRadius.circular(50),
                child: InkWell(
                  borderRadius: BorderRadius.circular(50),
                  onTap: () => ref.read(themeProvider.notifier).toggle(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: T.border),
                      borderRadius: BorderRadius.circular(50),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(
                        isLight ? Icons.dark_mode_outlined : Icons.favorite_outline,
                        size: 15,
                        color: T.accent,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isLight ? 'Modo Escuro' : 'Modo Casal',
                        style: TextStyle(
                          color: T.accent,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.miniEndTop,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              // ── Logo / Nome ──
              if (isLight) ...[
                // Tema claro: ícone coração + gradiente
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [T.gradStart, T.gradEnd],
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.favorite, color: Colors.white, size: 32),
                ),
                const SizedBox(height: 14),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Couple Finance',
                    style: GoogleFonts.playfairDisplay(
                      color: T.accent, fontSize: 32, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 6),
                Text('Finanças do casal em um só lugar',
                    style: TextStyle(color: T.txtMut, fontSize: 12)),
              ] else ...[
                // Tema escuro: mantém identidade com coração
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('❤️ Couple Finance',
                    style: GoogleFonts.playfairDisplay(
                      color: T.accent, fontSize: 32, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 6),
                Text('Sua vida financeira em ordem',
                    style: TextStyle(color: T.txtMut, fontSize: 12)),
              ],
              const SizedBox(height: 36),
              // ── Card de login ──
              FinCard(
                child: Column(children: [
                  TextField(
                    controller: _email,
                    style: TextStyle(color: T.txt, fontSize: 13),
                    decoration: finDeco('E-mail', icon: Icons.email_outlined),
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _senha,
                    style: TextStyle(color: T.txt, fontSize: 13),
                    decoration: finDeco('Senha', icon: Icons.lock_outline),
                    obscureText: true,
                  ),
                  if (_erro != null) ...[const SizedBox(height: 12), _ErrBox(_erro!)],
                  const SizedBox(height: 16),
                  _GoldFullBtn('Entrar', _entrar, loading: _loading),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _loading ? null : _cadastrar,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: T.accent, side: BorderSide(color: T.border),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Criar conta',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(children: [
                    Expanded(child: Divider(color: T.border)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text('ou', style: TextStyle(color: T.txtMut, fontSize: 11)),
                    ),
                    Expanded(child: Divider(color: T.border)),
                  ]),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed: _loading
                          ? null
                          : () async {
                              // Evita que o modo convidado carregue dados de casal da sessão anterior.
                              try { await supabase.auth.signOut(); } catch (_) {}
                              ref.invalidate(casalProvider);
                              if (!context.mounted) return;
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const NomeScreen(isGuest: true),
                                ),
                              );
                            },
                      icon: Icon(Icons.person_outline, size: 16, color: T.txtSec),
                      label: Text('Entrar como convidado',
                          style: TextStyle(color: T.txtSec, fontSize: 13)),
                      style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12)),
                    ),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() { _email.dispose(); _senha.dispose(); super.dispose(); }
}


// ========================================================
// DASHBOARD
// ========================================================
class DashboardScreen extends ConsumerWidget {
  final VoidCallback onNova, onVerTodas;
  final String nomeUsuario;
  final bool isGuest;
  const DashboardScreen({
    super.key, required this.onNova, required this.onVerTodas,
    required this.nomeUsuario, required this.isGuest,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (isGuest) {
      return _buildContent(GuestService.txs, GuestService.fetchContas(), GuestService.fetchMetas());
    }
    final txsAsync    = ref.watch(txsProvider);
    final contasAsync = ref.watch(contasProvider);
    final metasAsync  = ref.watch(metasProvider);
    return txsAsync.when(
      loading: () => Center(child: CircularProgressIndicator(color: T.accent)),
      error: (e, _) => Center(child: Text('Erro: $e', style: TextStyle(color: T.red))),
      data: (txs) => contasAsync.when(
        loading: () => Center(child: CircularProgressIndicator(color: T.accent)),
        error: (e, _) => _buildContent(txs, [], []),
        data:  (contas) => metasAsync.when(
          loading: () => _buildContent(txs, contas, []),
          error: (e, _) => _buildContent(txs, contas, []),
          data:  (metas) => _buildContent(txs, contas, metas),
        ),
      ),
    );
  }

  double calcRec(List<Transacao> txs) => txs.where((t) => t.isReceita).fold(0, (s, t) => s + t.valor);
  double _des(List<Transacao> txs) => txs.where((t) => !t.isReceita).fold(0, (s, t) => s + t.valor.abs());
  double _sal(List<Conta> c) => c.fold(0, (s, x) => s + x.saldo);
  double _eco(List<Transacao> txs) {
    final r = calcRec(txs);
    return r > 0 ? (r - _des(txs)) / r * 100 : 0;
  }

  Widget _buildContent(List<Transacao> txs, List<Conta> contas, List<Meta> metas) =>
      SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Consumer(builder: (context, ref, _) {
          final isLight = ref.watch(themeProvider);
          T.apply(isLight);
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CasalHeader(nomeUsuario: nomeUsuario, isGuest: isGuest, onNova: onNova),
            const SizedBox(height: 14),
            CasalSummaryCards(txs: txs, contas: contas),
            if (!isGuest && ref.watch(themeProvider) && ref.watch(casalProvider).temParceiro)
              const SizedBox(height: 12),
            _cards(txs, contas), const SizedBox(height: 12),
            if (metas.isNotEmpty) ...[
              _metaRecente(metas), const SizedBox(height: 12),
            ],
            _saldoChart(), const SizedBox(height: 10),
            _pizza(txs), const SizedBox(height: 10),
            Consumer(builder: (ctx, ref, _) => _graficoCasal(txs, ref)), const SizedBox(height: 10),
            _recentes(txs), const SizedBox(height: 20),
          ]);
        }),
      );

  Widget _cards(List<Transacao> txs, List<Conta> contas) {
    final items = [
      {'l': 'Saldo Total', 'v': brl(_sal(contas)),                   'c': T.accent,  'i': Icons.account_balance_wallet_outlined},
      {'l': 'Receitas',    'v': brl(calcRec(txs)),                      'c': T.green, 'i': Icons.arrow_upward},
      {'l': 'Despesas',    'v': brl(_des(txs)),                      'c': T.red,   'i': Icons.arrow_downward},
      {'l': 'Economia',    'v': '${_eco(txs).toStringAsFixed(1)}%',  'c': T.blue,  'i': Icons.savings_outlined},
    ];
    return GridView.count(
      crossAxisCount: 2, shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 1.65,
      children: items.map((it) {
        final c = it['c'] as Color;
        return FinCard(child: Stack(children: [
          Positioned(top: 0, right: 0, child: CIcon(c, it['i'] as IconData)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(it['l'] as String, style: TextStyle(fontSize: 9, color: T.txtMut, letterSpacing: .8)),
              const SizedBox(height: 4),
              Text(it['v'] as String,
                  style: GoogleFonts.playfairDisplay(fontSize: 14, fontWeight: FontWeight.w700, color: c)),
            ],
          ),
        ]));
      }).toList(),
    );
  }

  Widget _metaRecente(List<Meta> metas) {
    // Pega a meta mais recente que está em andamento, ou a primeira da lista
    final metasAtivas = metas.where((m) => m.status == 'em_andamento').toList();
    final meta = metasAtivas.isNotEmpty ? metasAtivas.first : metas.first;
    
    final cor = meta.corColor;
    return FinCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Meta em Andamento',
                style: TextStyle(fontSize: 10, color: T.txtMut, letterSpacing: .8)),
            const SizedBox(height: 4),
            Text(meta.nome,
                style: GoogleFonts.playfairDisplay(fontSize: 14, fontWeight: FontWeight.w700, color: cor),
                maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: cor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(_metaIcone(meta.icone), color: cor, size: 16),
          ),
        ]),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Acumulado', style: TextStyle(fontSize: 9, color: T.txtMut)),
              Text(brl(meta.valorAtual),
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: cor)),
            ]),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('Objetivo', style: TextStyle(fontSize: 9, color: T.txtMut)),
              Text(brl(meta.valorAlvo),
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: T.txtSec)),
            ]),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: meta.progresso,
            backgroundColor: T.border,
            valueColor: AlwaysStoppedAnimation(cor),
            minHeight: 6,
          ),
        ),
        const SizedBox(height: 6),
        Text('${meta.percentual.toStringAsFixed(1)}% concluído · Faltam ${brl(meta.valorAlvo - meta.valorAtual)}',
            style: TextStyle(fontSize: 10, color: cor, fontWeight: FontWeight.w600)),
      ]),
    );
  }

  Widget _saldoChart() {
    final spots = historicoSaldo.asMap().entries
        .map((e) => FlSpot(e.key.toDouble(), (e.value['saldo'] as double) / 1000))
        .toList();
    return FinCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Evolução do Saldo',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: T.txt)),
        const SizedBox(height: 12),
        SizedBox(
          height: 130,
          child: LineChart(LineChartData(
            gridData: FlGridData(
              show: true, drawVerticalLine: false,
              getDrawingHorizontalLine: (_) => FlLine(color: T.border, strokeWidth: 1),
            ),
            titlesData: FlTitlesData(
              leftTitles: AxisTitles(sideTitles: SideTitles(
                showTitles: true, reservedSize: 34,
                getTitlesWidget: (v, _) => Text('R\$${v.toStringAsFixed(0)}k',
                    style: TextStyle(fontSize: 7, color: T.txtMut)),
              )),
              bottomTitles: AxisTitles(sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, _) {
                  final i = v.toInt();
                  if (i < 0 || i >= historicoSaldo.length) return const SizedBox();
                  return Text(historicoSaldo[i]['mes'] as String,
                      style: TextStyle(fontSize: 8, color: T.txtMut));
                },
              )),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles:   const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),
            borderData: FlBorderData(show: false),
            lineBarsData: [
              LineChartBarData(
                spots: spots, isCurved: true, color: T.accent, barWidth: 2,
                dotData: const FlDotData(show: false),
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter, end: Alignment.bottomCenter,
                    colors: [T.accent.withValues(alpha: 0.3), T.accent.withValues(alpha: 0)],
                  ),
                ),
              ),
            ],
          )),
        ),
      ]),
    );
  }

  Widget _pizza(List<Transacao> txs) {
    final data = cats.entries.map((e) {
      final total = txs.where((t) => t.cat == e.key && !t.isReceita).fold(0.0, (s, t) => s + t.valor.abs());
      return MapEntry(e.key, total);
    }).toList();
    final totalReal = data.fold(0.0, (s, e) => s + e.value);

    if (totalReal == 0) {
      return FinCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Gastos por Categoria',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: T.txt)),
          const SizedBox(height: 12),
          Text('Sem despesas no período.', style: TextStyle(fontSize: 10, color: T.txtMut)),
        ]),
      );
    }

    final minSlice = totalReal * 0.035;
    final chartData = data.map((e) => MapEntry(e.key, e.value > 0 ? e.value : minSlice)).toList();

    return FinCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Gastos por Categoria',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: T.txt)),
        const SizedBox(height: 12),
        SizedBox(
          height: 150,
          child: Row(children: [
            Expanded(
              child: PieChart(PieChartData(
                sectionsSpace: 3, centerSpaceRadius: 30,
                sections: chartData.map((e) => PieChartSectionData(
                    value: e.value, color: cats[e.key]!.cor, radius: 38, showTitle: false)).toList(),
              )),
            ),
            const SizedBox(width: 10),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: data.map((e) {
                final pct = totalReal > 0 ? (e.value / totalReal * 100).toStringAsFixed(0) : '0';
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(children: [
                    Container(width: 7, height: 7,
                        decoration: BoxDecoration(color: cats[e.key]!.cor, shape: BoxShape.circle)),
                    const SizedBox(width: 4),
                    Text('${e.key} $pct%', style: TextStyle(fontSize: 8, color: T.txtSec)),
                  ]),
                );
              }).toList(),
            ),
          ]),
        ),
      ]),
    );
  }


  Widget _graficoCasal(List<Transacao> txs, WidgetRef ref) {
    final casal   = ref.watch(casalProvider);
    final isLight = ref.watch(themeProvider);
    if (!casal.temParceiro) return const SizedBox.shrink();

    final nome1 = casal.nome1 ?? 'Pessoa 1';
    final nome2 = casal.nome2 ?? 'Pessoa 2';

    // Calcular despesas por categoria para cada pessoa
    final categorias = cats.keys.toList();
    double calcDesp(String pessoa, String cat) => txs
        .where((t) => t.pessoa == pessoa && t.cat == cat && !t.isReceita)
        .fold(0.0, (s, t) => s + t.valor.abs());

    final totalP1 = categorias.fold(0.0, (s, c) => s + calcDesp('pessoa1', c));
    final totalP2 = categorias.fold(0.0, (s, c) => s + calcDesp('pessoa2', c));

    if (totalP1 == 0 && totalP2 == 0) return const SizedBox.shrink();

    final corP1 = isLight ? T.p1 : TDark.blue;
    final corP2 = isLight ? T.p2 : TDark.pink;

    // Top 4 categorias com mais gasto combinado
    final top = categorias
        .map((c) => MapEntry(c, calcDesp('pessoa1', c) + calcDesp('pessoa2', c)))
        .where((e) => e.value > 0)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topCats = top.take(4).map((e) => e.key).toList();

    return Container(
      decoration: BoxDecoration(
        color: T.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: T.border),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Gastos: $nome1 vs $nome2',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: T.txt)),
          Row(children: [
            Container(width: 10, height: 10,
                decoration: BoxDecoration(color: corP1, borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 4),
            Text(nome1, style: TextStyle(fontSize: 9, color: T.txtSec)),
            const SizedBox(width: 10),
            Container(width: 10, height: 10,
                decoration: BoxDecoration(color: corP2, borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 4),
            Text(nome2, style: TextStyle(fontSize: 9, color: T.txtSec)),
          ]),
        ]),
        const SizedBox(height: 14),
        // Barra horizontal para cada categoria
        ...topCats.map((cat) {
          final v1 = calcDesp('pessoa1', cat);
          final v2 = calcDesp('pessoa2', cat);
          final max = (v1 + v2) > 0 ? (v1 + v2) : 1.0;
          final info = cats[cat] ?? CatInfo(TDark.txtSec, Icons.more_horiz);
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(info.icon, size: 11, color: info.cor),
                const SizedBox(width: 5),
                Text(cat, style: TextStyle(fontSize: 10, color: T.txtSec)),
                const Spacer(),
                Text(brl(v1 + v2), style: TextStyle(fontSize: 9, color: T.txtMut)),
              ]),
              const SizedBox(height: 5),
              // Barra empilhada P1 + P2
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: SizedBox(
                  height: 8,
                  child: Row(children: [
                    Flexible(
                      flex: (v1 / max * 1000).toInt().clamp(0, 1000),
                      child: Container(color: corP1),
                    ),
                    Flexible(
                      flex: (v2 / max * 1000).toInt().clamp(0, 1000),
                      child: Container(color: corP2),
                    ),
                    if (v1 + v2 < max)
                      Flexible(
                        flex: ((max - v1 - v2) / max * 1000).toInt().clamp(0, 1000),
                        child: Container(color: T.border),
                      ),
                  ]),
                ),
              ),
              const SizedBox(height: 3),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(brl(v1), style: TextStyle(fontSize: 8, color: corP1, fontWeight: FontWeight.w600)),
                Text(brl(v2), style: TextStyle(fontSize: 8, color: corP2, fontWeight: FontWeight.w600)),
              ]),
            ]),
          );
        }),
        // Totais
        Divider(color: T.border, height: 20),
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          Column(children: [
            Text(nome1, style: TextStyle(fontSize: 9, color: T.txtMut)),
            const SizedBox(height: 2),
            Text(brl(totalP1),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: corP1)),
          ]),
          Container(width: 1, height: 30, color: T.border),
          Column(children: [
            Text(nome2, style: TextStyle(fontSize: 9, color: T.txtMut)),
            const SizedBox(height: 2),
            Text(brl(totalP2),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: corP2)),
          ]),
          Container(width: 1, height: 30, color: T.border),
          Column(children: [
            Text('Diferença', style: TextStyle(fontSize: 9, color: T.txtMut)),
            const SizedBox(height: 2),
            Text(brl((totalP1 - totalP2).abs()),
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                    color: totalP1 >= totalP2 ? corP1 : corP2)),
          ]),
        ]),
      ]),
    );
  }

  Widget _recentes(List<Transacao> txs) => FinCard(
    child: Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text('Transações Recentes',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: T.txt)),
        GestureDetector(
          onTap: onVerTodas,
          child: Text('Ver todas →',
              style: TextStyle(color: T.accent, fontSize: 11, fontWeight: FontWeight.w700)),
        ),
      ]),
      const SizedBox(height: 8),
      if (txs.isEmpty)
        Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Text('Nenhuma transação ainda.', style: TextStyle(fontSize: 11, color: T.txtMut)),
        )
      else
        ...txs.take(5).map((t) {
          final info = cats[t.cat] ?? CatInfo(T.txtSec, Icons.more_horiz);
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(children: [
              CIcon(info.cor, info.icon),
              const SizedBox(width: 9),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.desc,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: T.txt),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text('${t.data} · ${t.conta}', style: TextStyle(fontSize: 9, color: T.txtMut)),
                    if (supabase.auth.currentUser != null) Consumer(builder: (ctx, ref, _) => pessoaBadge(t.pessoa, ref.watch(casalProvider))),
                ]),
              ),
              Text(
                '${t.isReceita ? '+' : ''}${brl(t.valor.abs())}',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: t.isReceita ? T.green : T.red),
              ),
            ]),
          );
        }),
    ]),
  );
}

// ========================================================
// TRANSAÇÕES
// ========================================================
class TransacoesScreen extends ConsumerStatefulWidget {
  final VoidCallback onAdd;
  final bool isGuest;
  const TransacoesScreen({super.key, required this.onAdd, required this.isGuest});
  @override
  ConsumerState<TransacoesScreen> createState() => _TxState();
}

class _TxState extends ConsumerState<TransacoesScreen> {
  String _f = 'todos';
  String _fPessoa = 'todos';

  @override
  Widget build(BuildContext context) {
    if (widget.isGuest) return _buildList(GuestService.txs);
    final txsAsync = ref.watch(txsProvider);
    return txsAsync.when(
      loading: () => Center(child: CircularProgressIndicator(color: T.accent)),
      error: (e, _) => Center(child: Text('Erro: $e', style: TextStyle(color: T.red))),
      data: (allTxs) => _buildList(allTxs),
    );
  }

  Widget _buildList(List<Transacao> allTxs) {
    final filtered = allTxs.where((t) =>
      (_f == 'todos' || t.tipo == _f) &&
      (_fPessoa == 'todos' || t.pessoa == _fPessoa)
    ).toList();

    Widget filtrosRow() => Row(children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
            color: T.surface, borderRadius: BorderRadius.circular(9),
            border: Border.all(color: T.border)),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: _f, dropdownColor: T.surface,
            style: TextStyle(color: T.txtSec, fontSize: 11),
            isDense: true,
            items: const [
              DropdownMenuItem(value: 'todos',   child: Text('Todos')),
              DropdownMenuItem(value: 'receita', child: Text('Receitas')),
              DropdownMenuItem(value: 'despesa', child: Text('Despesas')),
            ],
            onChanged: (v) => setState(() => _f = v!),
          ),
        ),
      ),
      const SizedBox(width: 6),
      Consumer(builder: (ctx, ref, _) {
        final casal = ref.watch(casalProvider);
        final n1 = casal.nome1 ?? 'P1';
        final n2 = casal.nome2 ?? 'P2';
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
              color: T.surface, borderRadius: BorderRadius.circular(9),
              border: Border.all(color: T.border)),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _fPessoa, dropdownColor: T.surface,
              style: TextStyle(color: T.txtSec, fontSize: 11),
              isDense: true,
              items: [
                const DropdownMenuItem(value: 'todos', child: Text('Todos')),
                DropdownMenuItem(value: 'pessoa1', child: Text(n1)),
                DropdownMenuItem(value: 'pessoa2', child: Text(n2)),
                const DropdownMenuItem(value: 'compartilhado', child: Text('Casal')),
              ],
              onChanged: (v) => setState(() => _fPessoa = v!),
            ),
          ),
        );
      }),
      const SizedBox(width: 6),
      GoldBtn('Adicionar', Icons.add, widget.onAdd),
    ]);

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
        child: LayoutBuilder(builder: (context, constraints) {
          final isMobile = constraints.maxWidth < 760;
          if (!isMobile) {
            return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Expanded(child: SecTitle('Transações', sub: '${filtered.length} registros')),
              filtrosRow(),
            ]);
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SecTitle('Transações', sub: '${filtered.length} registros'),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: filtrosRow(),
              ),
            ],
          );
        }),
      ),
      Expanded(
        child: filtered.isEmpty
            ? Center(child: Text('Nenhuma transação.', style: TextStyle(color: T.txtMut, fontSize: 12)))
            : ListView.separated(
                padding: const EdgeInsets.all(14),
                itemCount: filtered.length,
                separatorBuilder: (context2, idx) => Divider(color: T.border, height: 1),
                itemBuilder: (_, i) {
                  final t = filtered[i];
                  final info = cats[t.cat] ?? CatInfo(T.txtSec, Icons.more_horiz);
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Row(children: [
                      CIcon(info.cor, info.icon),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(t.desc,
                              style: TextStyle(fontWeight: FontWeight.w500, fontSize: 12, color: T.txt),
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text('${t.data} · ${t.conta}', style: TextStyle(fontSize: 9, color: T.txtMut)),
                    if (supabase.auth.currentUser != null) Consumer(builder: (ctx, ref, _) => pessoaBadge(t.pessoa, ref.watch(casalProvider))),
                        ]),
                      ),
                      Bdg(t.cat, info.cor),
                      const SizedBox(width: 4),
                      if (supabase.auth.currentUser != null) Consumer(builder: (ctx, ref, _) => pessoaBadge(t.pessoa, ref.watch(casalProvider))),
                      const SizedBox(width: 7),
                      Text(
                        '${t.isReceita ? '+' : ''}${brl(t.valor.abs())}',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11,
                            color: t.isReceita ? T.green : T.red),
                      ),
                    ]),
                  );
                },
              ),
      ),
    ]);
  }
}

// ========================================================
// LEMBRETES
// ========================================================
class LembretesScreen extends ConsumerStatefulWidget {
  final bool isGuest;
  const LembretesScreen({super.key, required this.isGuest});
  @override
  ConsumerState<LembretesScreen> createState() => _LembretesState();
}

class _LembretesState extends ConsumerState<LembretesScreen> {
  late List<Lembrete> _guestLembretes;
  String _fPessoa = 'todos';

  @override
  void initState() {
    super.initState();
    _guestLembretes = GuestService.fetchLembretes();
  }

  void _reloadGuest() => setState(() => _guestLembretes = GuestService.fetchLembretes());

  void _abrirModal({Lembrete? lembrete}) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: _LembreteModal(
            isGuest: widget.isGuest,
            lembrete: lembrete,
            onSaved: () {
              if (widget.isGuest) _reloadGuest();
            },
          ),
        ),
      ),
    );
  }

  void _confirmarDelete(String id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: T.surface,
        title: Text('Excluir lembrete?', style: TextStyle(color: T.txt, fontSize: 16)),
        content: Text('Esta ação não pode ser desfeita.',
            style: TextStyle(color: T.txtMut, fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancelar', style: TextStyle(color: T.txtSec)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              if (widget.isGuest) {
                GuestService.deletarLembrete(id);
                _reloadGuest();
              } else {
                ref.read(lembretesProvider.notifier).deletar(id);
              }
            },
            child: Text('Excluir', style: TextStyle(color: T.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isGuest) {
      return _buildContent(context, _guestLembretes);
    }
    final state = ref.watch(lembretesProvider);
    return state.when(
      loading: () => Center(child: CircularProgressIndicator(color: T.accent)),
      error: (e, _) => Center(child: Text('Erro: $e', style: TextStyle(color: T.red))),
      data: (lembretes) => _buildContent(context, lembretes),
    );
  }

  Widget _buildContent(BuildContext context, List<Lembrete> lembretes) {
    final filtrados = lembretes.where((l) =>
        _fPessoa == 'todos' || l.pessoa == _fPessoa).toList();
    final p = filtrados.where((l) => l.status != 'pago').length;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(child: SecTitle('Lembretes', sub: '$p contas pendentes')),
          Row(children: [
            Consumer(builder: (ctx, ref, _) {
              final casal = ref.watch(casalProvider);
              final n1 = casal.nome1 ?? 'P1';
              final n2 = casal.nome2 ?? 'P2';
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                    color: T.surface, borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: T.border)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _fPessoa, dropdownColor: T.surface,
                    style: TextStyle(color: T.txtSec, fontSize: 11),
                    isDense: true,
                    items: [
                      const DropdownMenuItem(value: 'todos', child: Text('Todos')),
                      DropdownMenuItem(value: 'pessoa1', child: Text(n1)),
                      DropdownMenuItem(value: 'pessoa2', child: Text(n2)),
                      const DropdownMenuItem(value: 'compartilhado', child: Text('Casal')),
                    ],
                    onChanged: (v) => setState(() => _fPessoa = v!),
                  ),
                ),
              );
            }),
            const SizedBox(width: 8),
            GoldBtn('Adicionar', Icons.add, () => _abrirModal()),
          ]),
        ]),
        if (filtrados.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Column(children: [
                Icon(Icons.notifications_off_outlined, color: T.txtMut, size: 40),
                const SizedBox(height: 10),
                Text('Nenhum lembrete cadastrado.',
                    style: TextStyle(color: T.txtMut, fontSize: 12)),
              ]),
            ),
          )
        else
          LayoutBuilder(builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 560;
            return GridView.count(
              crossAxisCount: isNarrow ? 1 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: isNarrow ? 1.7 : 0.85,
              children: filtrados.map((l) => FinCard(
                leftColor: l.cor,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    CIcon(l.cor, l.icone),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          Bdg(l.label, l.cor),
                          if (supabase.auth.currentUser != null)
                            Consumer(builder: (ctx, ref, _) => pessoaBadge(l.pessoa, ref.watch(casalProvider))),
                          GestureDetector(
                            onTap: () => _abrirModal(lembrete: l),
                            child: Icon(Icons.edit_outlined, size: 13, color: T.txtMut),
                          ),
                          GestureDetector(
                            onTap: () => _confirmarDelete(l.id),
                            child: Icon(Icons.delete_outline, size: 13, color: T.red.withValues(alpha: 0.7)),
                          ),
                        ],
                      ),
                    ),
                  ]),
                  const SizedBox(height: 7),
                  Text(l.nome,
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 11, color: T.txt),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(brl(l.valor),
                      style: GoogleFonts.playfairDisplay(fontSize: 15, fontWeight: FontWeight.w700, color: l.cor)),
                  const SizedBox(height: 4),
                  Row(children: [
                    Icon(Icons.calendar_today, size: 8, color: T.txtMut),
                    const SizedBox(width: 3),
                    Expanded(
                      child: Text(l.vencimento,
                          style: TextStyle(fontSize: 9, color: T.txtMut),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                    ),
                  ]),
                  if (l.status != 'pago') ...[
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () {
                        if (widget.isGuest) {
                          GuestService.marcarPago(l.id);
                          _reloadGuest();
                        } else {
                          ref.read(lembretesProvider.notifier).marcarPago(l.id);
                        }
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                            color: T.border, borderRadius: BorderRadius.circular(7)),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(Icons.check_circle_outline, size: 11, color: T.txtSec),
                          SizedBox(width: 3),
                          Text('Marcar Pago',
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: T.txtSec)),
                        ]),
                      ),
                    ),
                  ],
                ]),
              )).toList(),
            );
          }),
      ]),
    );
  }
}

// Modal Lembrete
class _LembreteModal extends ConsumerStatefulWidget {
  final bool isGuest;
  final Lembrete? lembrete;
  final VoidCallback onSaved;
  const _LembreteModal({required this.isGuest, this.lembrete, required this.onSaved});
  @override
  ConsumerState<_LembreteModal> createState() => _LembreteModalState();
}

class _LembreteModalState extends ConsumerState<_LembreteModal> {
  final _nome  = TextEditingController();
  final _valor = TextEditingController();
  String _iconeStr = 'notifications';
  String _status = 'pendente';
  String _pessoa = 'compartilhado';
  DateTime _vencimento = DateTime.now().add(const Duration(days: 7));
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final l = widget.lembrete;
    if (l != null) {
      _nome.text    = l.nome;
      _valor.text   = l.valor.toStringAsFixed(2).replaceAll('.', ',');
      _iconeStr     = l.iconeStr;
      _status       = l.status;
      _pessoa       = l.pessoa;
      try { _vencimento = DateTime.parse(l.vencimento); } catch (_) {}
    }
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _vencimento,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (ctx, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: ColorScheme.dark(primary: T.accent, surface: T.surface),
        ),
        child: child!,
      ),
    );
    if (d != null) setState(() => _vencimento = d);
  }

  Future<void> _salvar() async {
    if (_nome.text.isEmpty || _valor.text.isEmpty) return;
    final v = double.tryParse(_valor.text.replaceAll(',', '.')) ?? 0;
    final l = Lembrete(
      id:         widget.lembrete?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      nome:       _nome.text.trim(),
      valor:      v.abs(),
      vencimento: DateFormat('yyyy-MM-dd').format(_vencimento),
      status:     _status,
      icone:      Lembrete._iconeFromString(_iconeStr),
      iconeStr:   _iconeStr,
      pessoa:     _pessoa,
    );
    setState(() => _loading = true);
    try {
      if (widget.isGuest) {
        if (widget.lembrete == null) {
          GuestService.inserirLembrete(l);
        } else {
          GuestService.atualizarLembrete(l);
        }
      } else {
        if (widget.lembrete == null) {
          await ref.read(lembretesProvider.notifier).adicionar(l);
        } else {
          await ref.read(lembretesProvider.notifier).atualizar(l);
        }
      }
      widget.onSaved();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro: $e'), backgroundColor: T.red),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final kb = MediaQuery.of(context).viewInsets.bottom;
    return SingleChildScrollView(
      reverse: true,
      child: Container(
        padding: EdgeInsets.fromLTRB(18, 18, 18, 18 + kb),
        decoration: BoxDecoration(
            color: T.surface, borderRadius: BorderRadius.all(Radius.circular(20))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(widget.lembrete == null ? 'Novo Lembrete' : 'Editar Lembrete',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: T.txt)),
            IconButton(
              icon: Icon(Icons.close, color: T.txtMut, size: 17),
              onPressed: () => Navigator.pop(context),
            ),
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: _nome,
            style: TextStyle(color: T.txt, fontSize: 13),
            decoration: finDeco('Nome do lembrete', icon: Icons.notifications_outlined),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _valor,
            style: TextStyle(color: T.txt, fontSize: 13),
            decoration: finDeco('Valor (R\$)', icon: Icons.attach_money),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 10),
          // Vencimento
          GestureDetector(
            onTap: _pickDate,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: T.bg, borderRadius: BorderRadius.circular(10),
                border: Border.all(color: T.border),
              ),
              child: Row(children: [
                Icon(Icons.calendar_today, color: T.txtMut, size: 16),
                const SizedBox(width: 10),
                Text('Vencimento: ${DateFormat('dd/MM/yyyy').format(_vencimento)}',
                    style: TextStyle(color: T.txt, fontSize: 13)),
              ]),
            ),
          ),
          const SizedBox(height: 10),
          // Ícone
          DropdownButtonFormField<String>(
            initialValue: _iconeStr,
            dropdownColor: T.surface,
            decoration: finDeco('Ícone'),
            style: TextStyle(color: T.txt, fontSize: 13),
            items: _tiposIcone.map((ic) => DropdownMenuItem(
              value: ic['value'],
              child: Row(children: [
                Icon(Lembrete._iconeFromString(ic['value']), size: 15, color: T.accent),
                const SizedBox(width: 8),
                Text(ic['label']!),
              ]),
            )).toList(),
            onChanged: (v) => setState(() => _iconeStr = v!),
          ),
          const SizedBox(height: 10),
          // Status
          DropdownButtonFormField<String>(
            initialValue: _status,
            dropdownColor: T.surface,
            decoration: finDeco('Status'),
            style: TextStyle(color: T.txt, fontSize: 13),
            items: const [
              DropdownMenuItem(value: 'pendente', child: Text('Pendente')),
              DropdownMenuItem(value: 'pago',     child: Text('Pago')),
              DropdownMenuItem(value: 'vencido',  child: Text('Vencido')),
            ],
            onChanged: (v) => setState(() => _status = v!),
          ),
          const SizedBox(height: 10),
          if (supabase.auth.currentUser != null)
            Consumer(builder: (ctx, ref, _) {
              final casal = ref.watch(casalProvider);
              return Column(children: [
                pessoaDropdown(_pessoa, casal, (v) => setState(() => _pessoa = v!)),
                const SizedBox(height: 10),
              ]);
            }),
          const SizedBox(height: 14),
          _GoldFullBtn(
            widget.lembrete == null ? 'Salvar Lembrete' : 'Atualizar Lembrete',
            _salvar, loading: _loading,
          ),
        ]),
      ),
    );
  }

  @override
  void dispose() { _nome.dispose(); _valor.dispose(); super.dispose(); }
}

// ========================================================
// ORÇAMENTO
// ========================================================
class OrcamentoScreen extends ConsumerStatefulWidget {
  final bool isGuest;
  const OrcamentoScreen({super.key, required this.isGuest});
  @override
  ConsumerState<OrcamentoScreen> createState() => _OrcState();
}

class _OrcState extends ConsumerState<OrcamentoScreen> {
  late List<Orcamento> _guestOrc;

  @override
  void initState() {
    super.initState();
    _guestOrc = GuestService.fetchOrcamentos();
  }

  void _reloadGuest() => setState(() => _guestOrc = GuestService.fetchOrcamentos());

  String get _mes => ref.watch(orcMesProvider);

  void _abrirModal({Orcamento? orc}) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: _OrcamentoModal(
            isGuest: widget.isGuest,
            orcamento: orc,
            mes: _mes,
            onSaved: () {
              if (widget.isGuest) _reloadGuest();
            },
          ),
        ),
      ),
    );
  }

  void _confirmarDelete(String id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: T.surface,
        title: Text('Excluir orçamento?', style: TextStyle(color: T.txt, fontSize: 16)),
        content: Text('Esta ação não pode ser desfeita.',
            style: TextStyle(color: T.txtMut, fontSize: 13)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context),
              child: Text('Cancelar', style: TextStyle(color: T.txtSec))),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              if (widget.isGuest) {
                GuestService.deletarOrcamento(id);
                _reloadGuest();
              } else {
                ref.read(orcamentosProvider.notifier).deletar(id);
              }
            },
            child: Text('Excluir', style: TextStyle(color: T.red)),
          ),
        ],
      ),
    );
  }

  // Calcula gastos a partir das transações do mês selecionado
  double _gastoCategoria(List<Transacao> txs, String cat, String mes) {
    return txs
        .where((t) => t.cat == cat && !t.isReceita && t.data.startsWith(mes))
        .fold(0.0, (s, t) => s + t.valor.abs());
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isGuest) {
      return _buildContent(_guestOrc, []);
    }
    final orcAsync = ref.watch(orcamentosProvider);
    final txsAsync = ref.watch(txsProvider);
    return orcAsync.when(
      loading: () => Center(child: CircularProgressIndicator(color: T.accent)),
      error: (e, _) => Center(child: Text('Erro: $e', style: TextStyle(color: T.red))),
      data: (orcs) => txsAsync.when(
        loading: () => _buildContent(orcs, []),
        error: (err, st) => _buildContent(orcs, []),
        data: (txs) => _buildContent(orcs, txs),
      ),
    );
  }

  Widget _buildContent(List<Orcamento> orcs, List<Transacao> txs) {
    final mes = _mes;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Orçamento',
                style: GoogleFonts.playfairDisplay(
                    fontSize: 22, fontWeight: FontWeight.w700, color: T.txt)),
            Text(mesLabel(mes), style: TextStyle(fontSize: 11, color: T.txtMut)),
          ]),
          Row(children: [
            _MesNav(
              mes: mes,
              onChange: (novoMes) => ref.read(orcMesProvider.notifier).set(novoMes),
            ),
            const SizedBox(width: 8),
            GoldBtn('Adicionar', Icons.add, () => _abrirModal()),
          ]),
        ]),
        const SizedBox(height: 14),
        if (orcs.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 40),
            child: Column(children: [
              Icon(Icons.track_changes_outlined, color: T.txtMut, size: 40),
              const SizedBox(height: 10),
              Text('Nenhum orçamento para este mês.',
                  style: TextStyle(color: T.txtMut, fontSize: 12)),
            ]),
          )
        else
          ...orcs.map((o) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _orcCard(o, txs, mes),
          )),
      ],
    );
  }

  Widget _orcCard(Orcamento o, List<Transacao> txs, String mes) {
    final gasto = widget.isGuest ? o.gasto : _gastoCategoria(txs, o.categoria, mes);
    final perc  = o.limite > 0 ? (gasto / o.limite * 100) : 0.0;
    final info  = cats[o.categoria] ?? CatInfo(T.txtSec, Icons.more_horiz);
    final cor   = perc > 90 ? T.red : perc > 70 ? T.yellow : T.green;
    return Container(
      decoration: BoxDecoration(
        color: T.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.fromBorderSide(BorderSide(color: T.border)),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Row(children: [
            CIcon(info.cor, info.icon, size: 13),
            const SizedBox(width: 8),
            Text(o.categoria,
                style: TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 13, color: T.txt)),
          ]),
          Row(children: [
            Bdg('${perc.toStringAsFixed(0)}%', cor),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => _abrirModal(orc: o),
              child: Icon(Icons.edit_outlined, size: 14, color: T.txtMut),
            ),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: () => _confirmarDelete(o.id),
              child: Icon(Icons.delete_outline,
                  size: 14, color: T.red.withValues(alpha: 0.7)),
            ),
          ]),
        ]),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Gasto: ${brl(gasto)}',
              style: TextStyle(fontSize: 11, color: T.txtMut)),
          Text('Limite: ${brl(o.limite)}',
              style: TextStyle(fontSize: 11, color: T.txtMut)),
        ]),
        const SizedBox(height: 6),
        FinBar(perc.toDouble()),
        const SizedBox(height: 6),
        Text('Restam ${brl(o.limite - gasto)}',
            style: TextStyle(
                fontSize: 11,
                color: cor,
                fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class _MesNav extends StatelessWidget {
  final String mes;
  final void Function(String) onChange;
  const _MesNav({required this.mes, required this.onChange});

  @override
  Widget build(BuildContext context) {
    DateTime dt;
    try { dt = DateFormat('yyyy-MM').parse(mes); } catch (_) { dt = DateTime.now(); }
    return Row(children: [
      GestureDetector(
        onTap: () {
          final prev = DateTime(dt.year, dt.month - 1);
          onChange(DateFormat('yyyy-MM').format(prev));
        },
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(8),
              border: Border.all(color: T.border)),
          child: Icon(Icons.chevron_left, color: T.txtSec, size: 14),
        ),
      ),
      const SizedBox(width: 4),
      GestureDetector(
        onTap: () {
          final next = DateTime(dt.year, dt.month + 1);
          onChange(DateFormat('yyyy-MM').format(next));
        },
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(color: T.surface, borderRadius: BorderRadius.circular(8),
              border: Border.all(color: T.border)),
          child: Icon(Icons.chevron_right, color: T.txtSec, size: 14),
        ),
      ),
    ]);
  }
}

// Modal Orçamento
class _OrcamentoModal extends ConsumerStatefulWidget {
  final bool isGuest;
  final Orcamento? orcamento;
  final String mes;
  final VoidCallback onSaved;
  const _OrcamentoModal({required this.isGuest, this.orcamento, required this.mes, required this.onSaved});
  @override
  ConsumerState<_OrcamentoModal> createState() => _OrcModalState();
}

class _OrcModalState extends ConsumerState<_OrcamentoModal> {
  final _limite = TextEditingController();
  String _cat = 'Compras';
  String _pessoa = 'compartilhado';
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final o = widget.orcamento;
    if (o != null) {
      _cat = o.categoria;
      _limite.text = o.limite.toStringAsFixed(2).replaceAll('.', ',');
      _pessoa = o.pessoa;
    }
  }

  Future<void> _salvar() async {
    if (_limite.text.isEmpty) return;
    final v = double.tryParse(_limite.text.replaceAll(',', '.')) ?? 0;
    final o = Orcamento(
      id:        widget.orcamento?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      categoria: _cat,
      mes:       widget.mes,
      limite:    v.abs(),
      pessoa:    _pessoa,
    );
    setState(() => _loading = true);
    try {
      if (widget.isGuest) {
        if (widget.orcamento == null) {
          GuestService.inserirOrcamento(o);
        } else {
          GuestService.atualizarOrcamento(o);
        }
      } else {
        if (widget.orcamento == null) {
          await ref.read(orcamentosProvider.notifier).adicionar(o);
        } else {
          await ref.read(orcamentosProvider.notifier).atualizar(o);
        }
      }
      widget.onSaved();
      if (mounted) { Navigator.pop(context); }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro: $e'), backgroundColor: T.red),
        );
      }
    } finally {
      if (mounted) { setState(() => _loading = false); }
    }
  }

  @override
  Widget build(BuildContext context) {
    final kb = MediaQuery.of(context).viewInsets.bottom;
    return SingleChildScrollView(
      reverse: true,
      child: Container(
        padding: EdgeInsets.fromLTRB(18, 18, 18, 18 + kb),
        decoration: BoxDecoration(
            color: T.surface, borderRadius: BorderRadius.all(Radius.circular(20))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(widget.orcamento == null ? 'Novo Orçamento' : 'Editar Orçamento',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: T.txt)),
            IconButton(
              icon: Icon(Icons.close, color: T.txtMut, size: 17),
              onPressed: () => Navigator.pop(context),
            ),
          ]),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _cat,
            dropdownColor: T.surface,
            decoration: finDeco('Categoria'),
            style: TextStyle(color: T.txt, fontSize: 13),
            items: cats.keys.map((c) => DropdownMenuItem(
              value: c,
              child: Row(children: [
                Icon(cats[c]!.icon, size: 14, color: cats[c]!.cor),
                const SizedBox(width: 8),
                Text(c),
              ]),
            )).toList(),
            onChanged: (v) => setState(() => _cat = v!),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _limite,
            style: TextStyle(color: T.txt, fontSize: 13),
            decoration: finDeco('Limite mensal (R\$)', icon: Icons.attach_money),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 10),
          if (supabase.auth.currentUser != null)
            Consumer(builder: (ctx, ref, _) {
              final casal = ref.watch(casalProvider);
              return Column(children: [
                pessoaDropdown(_pessoa, casal, (v) => setState(() => _pessoa = v!)),
                const SizedBox(height: 10),
              ]);
            }),
          const SizedBox(height: 14),
          _GoldFullBtn(
            widget.orcamento == null ? 'Salvar Orçamento' : 'Atualizar Orçamento',
            _salvar, loading: _loading,
          ),
        ]),
      ),
    );
  }

  @override
  void dispose() { _limite.dispose(); super.dispose(); }
}

// ========================================================
// CONTAS — tela + modais
// ========================================================
class ContasScreen extends ConsumerStatefulWidget {
  final bool isGuest;
  const ContasScreen({super.key, required this.isGuest});
  @override
  ConsumerState<ContasScreen> createState() => _ContasState();
}

class _ContasState extends ConsumerState<ContasScreen> {
  late List<Conta> _guestContas;

  @override
  void initState() {
    super.initState();
    _guestContas = GuestService.fetchContas();
  }

  void _reloadGuest() => setState(() => _guestContas = GuestService.fetchContas());

  void _abrirModal({Conta? conta}) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: _ContaModal(
            isGuest: widget.isGuest,
            conta: conta,
            onSaved: () {
              if (widget.isGuest) _reloadGuest();
            },
          ),
        ),
      ),
    );
  }

  void _confirmarDelete(String id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: T.surface,
        title: Text('Excluir conta?', style: TextStyle(color: T.txt, fontSize: 16)),
        content: Text('Esta ação não pode ser desfeita.',
            style: TextStyle(color: T.txtMut, fontSize: 13)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context),
              child: Text('Cancelar', style: TextStyle(color: T.txtSec))),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              if (widget.isGuest) {
                GuestService.deletarConta(id);
                _reloadGuest();
              } else {
                ref.read(contasProvider.notifier).deletar(id);
              }
            },
            child: Text('Excluir', style: TextStyle(color: T.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, ) {
    if (widget.isGuest) return _buildContent(_guestContas);
    final contasAsync = ref.watch(contasProvider);
    return contasAsync.when(
      loading: () => Center(child: CircularProgressIndicator(color: T.accent)),
      error: (e, _) => Center(child: Text('Erro: $e', style: TextStyle(color: T.red))),
      data: (contas) => _buildContent(contas),
    );
  }

  Widget _buildContent(List<Conta> contas) {
    final saldoTotal = contas.fold(0.0, (s, c) => s + c.saldo);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Contas e Carteiras',
                  style: GoogleFonts.playfairDisplay(
                      fontSize: 22, fontWeight: FontWeight.w700, color: T.txt)),
              Text('Saldo total: ${brl(saldoTotal)}',
                  style: TextStyle(fontSize: 11, color: T.txtMut)),
            ]),
          ),
          const SizedBox(width: 8),
          GoldBtn('Adicionar', Icons.add, () => _abrirModal()),
        ]),
        const SizedBox(height: 14),
        if (contas.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Column(children: [
                Icon(Icons.account_balance_wallet_outlined, color: T.txtMut, size: 40),
                const SizedBox(height: 10),
                Text('Nenhuma conta cadastrada.',
                    style: TextStyle(color: T.txtMut, fontSize: 12)),
              ]),
            ),
          )
        else
          GridView.count(
            crossAxisCount: 2, shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 1.05,
            children: contas.map((c) => FinCard(
              topColor: c.cor,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(c.nome,
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: T.txt),
                          overflow: TextOverflow.ellipsis),
                      Text(c.tipo, style: TextStyle(fontSize: 9, color: T.txtMut)),
                    ]),
                  ),
                  Row(children: [
                    GestureDetector(
                      onTap: () => _abrirModal(conta: c),
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(color: c.cor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(7)),
                        child: Icon(Icons.edit_outlined, color: c.cor, size: 12),
                      ),
                    ),
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: () => _confirmarDelete(c.id),
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(color: T.red.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(7)),
                        child: Icon(Icons.delete_outline, color: T.red.withValues(alpha: 0.8), size: 12),
                      ),
                    ),
                  ]),
                ]),
                const SizedBox(height: 8),
                Text(brl(c.saldo),
                    style: GoogleFonts.playfairDisplay(
                        fontSize: 17, fontWeight: FontWeight.w700,
                        color: c.saldo >= 0 ? T.txt : T.red)),
                if (c.limite != null) ...[
                  const SizedBox(height: 7),
                  Text('Limite: ${brl(c.limite!)}', style: TextStyle(fontSize: 9, color: T.txtMut)),
                  const SizedBox(height: 3),
                  FinBar(c.saldo.abs() / c.limite! * 100),
                  const SizedBox(height: 3),
                  Text('Disponível: ${brl(c.limite! + c.saldo)}',
                      style: TextStyle(fontSize: 8, color: T.txtMut)),
                ],
              ]),
            )).toList(),
          ),
      ]),
    );
  }
}

// Modal Conta
class _ContaModal extends ConsumerStatefulWidget {
  final bool isGuest;
  final Conta? conta;
  final VoidCallback onSaved;
  const _ContaModal({required this.isGuest, this.conta, required this.onSaved});
  @override
  ConsumerState<_ContaModal> createState() => _ContaModalState();
}

class _ContaModalState extends ConsumerState<_ContaModal> {
  final _nome   = TextEditingController();
  final _saldo  = TextEditingController();
  final _limite = TextEditingController();
  String _tipo   = 'Conta Corrente';
  String _corHex  = '#D4A847';
  String _pessoa  = 'compartilhado';
  bool _loading   = false;

  @override
  void initState() {
    super.initState();
    final c = widget.conta;
    if (c != null) {
      _nome.text  = c.nome;
      _saldo.text = c.saldo.toStringAsFixed(2).replaceAll('.', ',');
      _tipo       = c.tipo;
      final hex = '#${c.cor.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
      _corHex = _coresConta.any((x) => x['hex']!.toUpperCase() == hex.toUpperCase())
          ? hex.toUpperCase()
          : '#D4A847';
      _pessoa = c.pessoa;
      if (c.limite != null) {
        _limite.text = c.limite!.toStringAsFixed(2).replaceAll('.', ',');
      }
    }
  }

  Future<void> _salvar() async {
    if (_nome.text.isEmpty || _saldo.text.isEmpty) return;
    final s = double.tryParse(_saldo.text.replaceAll(',', '.')) ?? 0;
    final l = _limite.text.isNotEmpty
        ? double.tryParse(_limite.text.replaceAll(',', '.'))
        : null;
    final hexClean = _corHex.replaceFirst('#', '');
    final corColor = Color(int.tryParse('FF$hexClean', radix: 16) ?? 0xFFD4A847);
    final c = Conta(
      id:     widget.conta?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      nome:   _nome.text.trim(),
      tipo:   _tipo,
      saldo:  s,
      cor:    corColor,
      limite: l?.abs(),
      pessoa: _pessoa,
    );
    setState(() => _loading = true);
    try {
      if (widget.isGuest) {
        if (widget.conta == null) {
          GuestService.inserirConta(c);
        } else {
          GuestService.atualizarConta(c);
        }
      } else {
        if (widget.conta == null) {
          await ref.read(contasProvider.notifier).adicionar(c);
        } else {
          await ref.read(contasProvider.notifier).atualizar(c);
        }
      }
      widget.onSaved();
      if (mounted) { Navigator.pop(context); }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro: $e'), backgroundColor: T.red),
        );
      }
    } finally {
      if (mounted) { setState(() => _loading = false); }
    }
  }

  @override
  Widget build(BuildContext context) {
    final kb = MediaQuery.of(context).viewInsets.bottom;
    return SingleChildScrollView(
      reverse: true,
      child: Container(
        padding: EdgeInsets.fromLTRB(18, 18, 18, 18 + kb),
        decoration: BoxDecoration(
            color: T.surface, borderRadius: BorderRadius.all(Radius.circular(20))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(widget.conta == null ? 'Nova Conta' : 'Editar Conta',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: T.txt)),
            IconButton(
              icon: Icon(Icons.close, color: T.txtMut, size: 17),
              onPressed: () => Navigator.pop(context),
            ),
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: _nome,
            style: TextStyle(color: T.txt, fontSize: 13),
            decoration: finDeco('Nome da conta', icon: Icons.account_balance_outlined),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _tipo,
            dropdownColor: T.surface,
            decoration: finDeco('Tipo de conta'),
            style: TextStyle(color: T.txt, fontSize: 13),
            items: _tiposConta.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
            onChanged: (v) => setState(() => _tipo = v!),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _saldo,
            style: TextStyle(color: T.txt, fontSize: 13),
            decoration: finDeco('Saldo atual (R\$)', icon: Icons.attach_money),
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _limite,
            style: TextStyle(color: T.txt, fontSize: 13),
            decoration: finDeco('Limite (R\$) — opcional', icon: Icons.credit_card),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 10),
          // Seletor de cor
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Cor da conta', style: TextStyle(fontSize: 11, color: T.txtMut)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: _coresConta.map((cor) {
                final selected = _corHex.toUpperCase() == cor['hex']!.toUpperCase();
                final hexClean = cor['hex']!.replaceFirst('#', '');
                final c = Color(int.tryParse('FF$hexClean', radix: 16) ?? 0xFFD4A847);
                return GestureDetector(
                  onTap: () => setState(() => _corHex = cor['hex']!),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 28, height: 28,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? Colors.white : Colors.transparent, width: 2,
                      ),
                      boxShadow: selected ? [BoxShadow(color: c.withValues(alpha: 0.6), blurRadius: 6)] : [],
                    ),
                    child: selected ? const Icon(Icons.check, size: 14, color: Colors.white) : null,
                  ),
                );
              }).toList(),
            ),
          ]),
          const SizedBox(height: 10),
          if (supabase.auth.currentUser != null)
            Consumer(builder: (ctx, ref, _) {
              final casal = ref.watch(casalProvider);
              return Column(children: [
                pessoaDropdown(_pessoa, casal, (v) => setState(() => _pessoa = v!)),
                const SizedBox(height: 10),
              ]);
            }),
          const SizedBox(height: 14),
          _GoldFullBtn(
            widget.conta == null ? 'Salvar Conta' : 'Atualizar Conta',
            _salvar, loading: _loading,
          ),
        ]),
      ),
    );
  }

  @override
  void dispose() { _nome.dispose(); _saldo.dispose(); _limite.dispose(); super.dispose(); }
}

// ========================================================
// MODAL NOVA TRANSAÇÃO
// ========================================================
class NovaTransacaoModal extends ConsumerStatefulWidget {
  final bool isGuest;
  const NovaTransacaoModal({super.key, required this.isGuest});
  @override
  ConsumerState<NovaTransacaoModal> createState() => _ModalState();
}

class _ModalState extends ConsumerState<NovaTransacaoModal> {
  final _desc  = TextEditingController();
  final _valor = TextEditingController();
  String _cat = 'Compras', _tipo = 'despesa', _conta = 'Nubank', _pessoa = 'compartilhado';
  final _contaCtrl = TextEditingController();
  bool _loading = false;

  Widget _drop(String label, String val, List<String> opts, void Function(String?) cb) =>
      DropdownButtonFormField<String>(
        initialValue: val,
        dropdownColor: T.surface,
        decoration: finDeco(label),
        style: TextStyle(color: T.txt, fontSize: 13),
        items: opts.map((o) => DropdownMenuItem(value: o, child: Text(o))).toList(),
        onChanged: cb,
      );

  Future<void> _salvar() async {
    if (_desc.text.isEmpty || _valor.text.isEmpty) return;
    final v = double.tryParse(_valor.text.replaceAll(',', '.')) ?? 0;
    if (v <= 0) return;
    final contaFinal = _contaCtrl.text.trim().isNotEmpty ? _contaCtrl.text.trim() : _conta.trim();
    final delta      = _tipo == 'despesa' ? -v.abs() : v.abs();
    final t = Transacao(
      id:     DateTime.now().millisecondsSinceEpoch.toString(),
      desc:   _desc.text,
      cat:    _cat,
      tipo:   _tipo,
      conta:  contaFinal,
      valor:  delta,
      data:   DateTime.now().toString().split(' ')[0],
      pessoa: _pessoa,
    );
    if (widget.isGuest) {
      GuestService.inserirTransacao(t); // já atualiza saldo local
      if (mounted) Navigator.pop(context);
      return;
    }
    setState(() => _loading = true);
    try {
      await ref.read(txsProvider.notifier).adicionar(t);
      if (contaFinal.isNotEmpty) {
        await _svc.atualizarSaldoConta(contaFinal, delta);
        ref.read(contasProvider.notifier).aplicarDeltaLocal(contaFinal, delta);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro: $e'), backgroundColor: T.red),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final kb = MediaQuery.of(context).viewInsets.bottom;
    final contas = widget.isGuest
        ? GuestService.fetchContas()
        : (ref.watch(contasProvider).whenOrNull(data: (l) => l) ?? const <Conta>[]);
    final contasNomes = contas.map((c) => c.nome).toSet().toList()..sort();
    if (_contaCtrl.text.trim().isEmpty) {
      _contaCtrl.text = _conta;
    }
    return SingleChildScrollView(
      reverse: true,
      child: Container(
        padding: EdgeInsets.fromLTRB(18, 18, 18, 18 + kb),
        decoration: BoxDecoration(
            color: T.surface, borderRadius: BorderRadius.all(Radius.circular(20))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Nova Transação',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: T.txt)),
            IconButton(
              icon: Icon(Icons.close, color: T.txtMut, size: 17),
              onPressed: () => Navigator.pop(context),
            ),
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: _desc,
            style: TextStyle(color: T.txt, fontSize: 13),
            decoration: finDeco('Descrição'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _valor,
            style: TextStyle(color: T.txt, fontSize: 13),
            decoration: finDeco('Valor (R\$)', icon: Icons.attach_money),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 10),
          _drop('Categoria', _cat, cats.keys.toList(), (v) => setState(() => _cat = v!)),
          const SizedBox(height: 10),
          _drop('Tipo', _tipo, ['despesa', 'receita'], (v) => setState(() => _tipo = v!)),
          const SizedBox(height: 10),
          Autocomplete<String>(
            initialValue: TextEditingValue(text: _contaCtrl.text),
            optionsBuilder: (TextEditingValue v) {
              final q = v.text.trim().toLowerCase();
              if (q.isEmpty) return contasNomes;
              return contasNomes.where((c) => c.toLowerCase().contains(q));
            },
            onSelected: (sel) => setState(() {
              _conta = sel;
              _contaCtrl.text = sel;
            }),
            fieldViewBuilder: (ctx, controller, focusNode, onSubmit) {
              // Mantém referência para não perder o valor ao rebuild
              if (!identical(controller, _contaCtrl)) {
                controller.text = _contaCtrl.text;
              }
              return TextField(
                controller: _contaCtrl,
                focusNode: focusNode,
                style: TextStyle(color: T.txt, fontSize: 13),
                decoration: finDeco('Conta', icon: Icons.account_balance_wallet_outlined).copyWith(
                  hintText: contasNomes.isEmpty ? 'Digite o nome da conta' : 'Selecione ou digite',
                ),
                onChanged: (txt) => setState(() => _conta = txt.trim()),
                onSubmitted: (_) => onSubmit(),
              );
            },
          ),
          const SizedBox(height: 10),
          if (supabase.auth.currentUser != null)
            Consumer(builder: (ctx, ref, _) {
              final casal = ref.watch(casalProvider);
              return Column(children: [
                pessoaDropdown(_pessoa, casal, (v) => setState(() => _pessoa = v!)),
                const SizedBox(height: 10),
              ]);
            }),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _loading ? null : _salvar,
              icon: _loading
                  ? const SizedBox(width: 14, height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                  : const Icon(Icons.add, size: 14),
              label: const Text('Adicionar Transação'),
              style: ElevatedButton.styleFrom(
                backgroundColor: T.accent, foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                elevation: 0,
              ),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  void dispose() { _desc.dispose(); _valor.dispose(); _contaCtrl.dispose(); super.dispose(); }
}

// ========================================================
// METAS FINANCEIRAS
// ========================================================

IconData _metaIcone(String? s) {
  switch (s) {
    case 'home':    return Icons.home_outlined;
    case 'car':     return Icons.directions_car_outlined;
    case 'travel':  return Icons.flight_outlined;
    case 'school':  return Icons.school_outlined;
    case 'health':  return Icons.favorite_outline;
    case 'devices': return Icons.devices_outlined;
    case 'savings': return Icons.savings_outlined;
    case 'gift':    return Icons.card_giftcard_outlined;
    case 'other':   return Icons.flag_outlined;
    default:        return Icons.star_outline;
  }
}

class MetasScreen extends ConsumerStatefulWidget {
  final bool isGuest;
  const MetasScreen({super.key, required this.isGuest});
  @override
  ConsumerState<MetasScreen> createState() => _MetasState();
}

class _MetasState extends ConsumerState<MetasScreen> {
  late List<Meta> _guestMetas;

  @override
  void initState() {
    super.initState();
    _guestMetas = GuestService.fetchMetas();
  }

  void _reloadGuest() => setState(() => _guestMetas = GuestService.fetchMetas());

  void _abrirModal({Meta? meta}) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: _MetaModal(
            isGuest: widget.isGuest,
            meta: meta,
            onSaved: () { if (widget.isGuest) _reloadGuest(); },
          ),
        ),
      ),
    );
  }

  void _abrirAporte(Meta meta) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: _AporteModal(
            isGuest: widget.isGuest,
            meta: meta,
            onSaved: () { if (widget.isGuest) _reloadGuest(); },
          ),
        ),
      ),
    );
  }

  void _confirmarDelete(String id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: T.surface,
        title: Text('Excluir meta?',
            style: TextStyle(color: T.txt, fontSize: 16)),
        content: Text('Esta ação não pode ser desfeita.',
            style: TextStyle(color: T.txtMut, fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancelar', style: TextStyle(color: T.txtSec)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              if (widget.isGuest) {
                GuestService.deletarMeta(id);
                _reloadGuest();
              } else {
                ref.read(metasProvider.notifier).deletar(id);
              }
            },
            child: Text('Excluir', style: TextStyle(color: T.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isGuest) return _buildContent(_guestMetas);
    final async = ref.watch(metasProvider);
    return async.when(
      loading: () => Center(child: CircularProgressIndicator(color: T.accent)),
      error: (e, _) => Center(child: Text('Erro: $e', style: TextStyle(color: T.red))),
      data: _buildContent,
    );
  }

  Widget _buildContent(List<Meta> metas) {
    final ativas    = metas.where((m) => m.status == 'em_andamento').toList();
    final concluidas = metas.where((m) => m.status == 'concluida').toList();
    final canceladas = metas.where((m) => m.status == 'cancelada').toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Metas Financeiras',
                  style: GoogleFonts.playfairDisplay(
                      fontSize: 22, fontWeight: FontWeight.w700, color: T.txt)),
              Text('${ativas.length} em andamento · ${concluidas.length} concluidas',
                  style: TextStyle(fontSize: 11, color: T.txtMut)),
            ]),
          ),
          const SizedBox(width: 8),
          GoldBtn('Adicionar', Icons.add, () => _abrirModal()),
        ]),
        const SizedBox(height: 14),

        if (metas.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 48),
            child: Column(children: [
              Icon(Icons.flag_outlined, color: T.txtMut, size: 48),
              const SizedBox(height: 12),
              Text('Nenhuma meta criada ainda.',
                  style: TextStyle(color: T.txtMut, fontSize: 13)),
              const SizedBox(height: 6),
              Text('Crie sua primeira meta financeira!',
                  style: TextStyle(color: T.txtMut, fontSize: 11)),
            ]),
          ),

        if (ativas.isNotEmpty) ...[
          ...ativas.map((m) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _metaCard(m),
          )),
        ],

        if (concluidas.isNotEmpty) ...[
          const SizedBox(height: 4),
          Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Row(children: [
              Icon(Icons.check_circle_outline, size: 13, color: T.green),
              SizedBox(width: 6),
              Text('Concluidas', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: T.green)),
            ]),
          ),
          ...concluidas.map((m) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _metaCard(m),
          )),
        ],

        if (canceladas.isNotEmpty) ...[
          const SizedBox(height: 4),
          Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Row(children: [
              Icon(Icons.cancel_outlined, size: 13, color: T.txtMut),
              SizedBox(width: 6),
              Text('Canceladas', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: T.txtMut)),
            ]),
          ),
          ...canceladas.map((m) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _metaCard(m),
          )),
        ],
      ],
    );
  }

  Widget _metaCard(Meta m) {
    final cor = m.corColor;
    final statusCor = m.concluida ? T.green : m.cancelada ? T.txtMut : cor;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: statusCor),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: T.surface,
                  border: Border(
                    top:    BorderSide(color: T.border),
                    right:  BorderSide(color: T.border),
                    bottom: BorderSide(color: T.border),
                  ),
                ),
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: statusCor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(_metaIcone(m.icone), color: statusCor, size: 16),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.nome,
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: T.txt),
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                            if (m.descricao != null && m.descricao!.isNotEmpty)
                              Text(m.descricao!,
                                  style: TextStyle(fontSize: 10, color: T.txtMut),
                                  maxLines: 1, overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Bdg(
                        m.concluida ? 'Concluida' : m.cancelada ? 'Cancelada' : 'Em andamento',
                        statusCor,
                      ),
                      const SizedBox(width: 4),
                      if (supabase.auth.currentUser != null) Consumer(builder: (ctx, ref, _) => pessoaBadge(m.pessoa, ref.watch(casalProvider))),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () => _abrirModal(meta: m),
                        child: Icon(Icons.edit_outlined, size: 14, color: T.txtMut),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () => _confirmarDelete(m.id),
                        child: Icon(Icons.delete_outline, size: 14, color: T.red.withValues(alpha: 0.7)),
                      ),
                    ]),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Acumulado', style: TextStyle(fontSize: 9, color: T.txtMut)),
                          Text(brl(m.valorAtual),
                              style: GoogleFonts.playfairDisplay(
                                  fontSize: 16, fontWeight: FontWeight.w700, color: statusCor)),
                        ]),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Text('Objetivo', style: TextStyle(fontSize: 9, color: T.txtMut)),
                          Text(brl(m.valorAlvo),
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: T.txtSec)),
                        ]),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: m.progresso,
                        backgroundColor: T.border,
                        valueColor: AlwaysStoppedAnimation(statusCor),
                        minHeight: 6,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${m.percentual.toStringAsFixed(1)}% concluido',
                            style: TextStyle(fontSize: 10, color: statusCor, fontWeight: FontWeight.w600)),
                        if (m.prazo != null)
                          Row(children: [
                            Icon(Icons.calendar_today, size: 9, color: T.txtMut),
                            const SizedBox(width: 3),
                            Text(_formatarPrazo(m.prazo!),
                                style: TextStyle(fontSize: 9, color: T.txtMut)),
                          ]),
                      ],
                    ),
                    if (!m.concluida && !m.cancelada) ...[
                      const SizedBox(height: 6),
                      Text('Faltam ${brl(m.valorAlvo - m.valorAtual)}',
                          style: TextStyle(fontSize: 11, color: T.txtMut)),
                      const SizedBox(height: 10),
                      GestureDetector(
                        onTap: () => _abrirAporte(m),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: statusCor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: statusCor.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_circle_outline, size: 14, color: statusCor),
                              const SizedBox(width: 6),
                              Text('Registrar aporte',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: statusCor)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatarPrazo(String prazo) {
    try {
      final dt = DateTime.parse(prazo);
      return DateFormat('dd/MM/yyyy').format(dt);
    } catch (_) {
      return prazo;
    }
  }
}

// Modal Meta (criar/editar)
class _MetaModal extends ConsumerStatefulWidget {
  final bool isGuest;
  final Meta? meta;
  final VoidCallback onSaved;
  const _MetaModal({required this.isGuest, this.meta, required this.onSaved});
  @override
  ConsumerState<_MetaModal> createState() => _MetaModalState();
}

class _MetaModalState extends ConsumerState<_MetaModal> {
  final _nome     = TextEditingController();
  final _desc     = TextEditingController();
  final _alvo     = TextEditingController();
  final _atual    = TextEditingController();
  String _icone   = 'star';
  String _corHex  = '#D4A847';
  String _status  = 'em_andamento';
  String _pessoa  = 'compartilhado';
  DateTime? _prazo;
  bool _loading   = false;

  @override
  void initState() {
    super.initState();
    final m = widget.meta;
    if (m != null) {
      _nome.text  = m.nome;
      _desc.text  = m.descricao ?? '';
      _alvo.text  = m.valorAlvo.toStringAsFixed(2).replaceAll('.', ',');
      _atual.text = m.valorAtual.toStringAsFixed(2).replaceAll('.', ',');
      _icone      = m.icone;
      _corHex     = m.cor;
      _status     = m.status;
      _pessoa     = m.pessoa;
      if (m.prazo != null) {
        try { _prazo = DateTime.parse(m.prazo!); } catch (_) {}
      }
    }
  }

  Future<void> _pickPrazo() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _prazo ?? DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime(2035),
      builder: (ctx, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: ColorScheme.dark(primary: T.accent, surface: T.surface),
        ),
        child: child!,
      ),
    );
    if (d != null) setState(() => _prazo = d);
  }

  Future<void> _salvar() async {
    if (_nome.text.isEmpty || _alvo.text.isEmpty) return;
    final alvo  = double.tryParse(_alvo.text.replaceAll(',', '.')) ?? 0;
    final atual = double.tryParse(_atual.text.replaceAll(',', '.')) ?? 0;
    final m = Meta(
      id:         widget.meta?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      nome:       _nome.text.trim(),
      descricao:  _desc.text.trim().isEmpty ? null : _desc.text.trim(),
      valorAlvo:  alvo.abs(),
      valorAtual: atual.abs(),
      prazo:      _prazo != null ? DateFormat('yyyy-MM-dd').format(_prazo!) : null,
      icone:      _icone,
      cor:        _corHex,
      status:     _status,
      pessoa:     _pessoa,
    );
    setState(() => _loading = true);
    try {
      if (widget.isGuest) {
        if (widget.meta == null) {
          GuestService.inserirMeta(m);
        } else {
          GuestService.atualizarMeta(m);
        }
      } else {
        if (widget.meta == null) {
          await ref.read(metasProvider.notifier).adicionar(m);
        } else {
          await ref.read(metasProvider.notifier).atualizar(m);
        }
      }
      widget.onSaved();
      if (mounted) { Navigator.pop(context); }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro: $e'), backgroundColor: T.red),
        );
      }
    } finally {
      if (mounted) { setState(() => _loading = false); }
    }
  }

  @override
  Widget build(BuildContext context) {
    final kb = MediaQuery.of(context).viewInsets.bottom;
    return SingleChildScrollView(
      reverse: true,
      child: Container(
        padding: EdgeInsets.fromLTRB(18, 18, 18, 18 + kb),
        decoration: BoxDecoration(
            color: T.surface,
            borderRadius: BorderRadius.all(Radius.circular(20))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(widget.meta == null ? 'Nova Meta' : 'Editar Meta',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700, color: T.txt)),
            IconButton(
              icon: Icon(Icons.close, color: T.txtMut, size: 17),
              onPressed: () => Navigator.pop(context),
            ),
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: _nome,
            style: TextStyle(color: T.txt, fontSize: 13),
            decoration: finDeco('Nome da meta', icon: Icons.flag_outlined),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _desc,
            style: TextStyle(color: T.txt, fontSize: 13),
            decoration: finDeco('Descrição (opcional)', icon: Icons.notes_outlined),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _alvo,
            style: TextStyle(color: T.txt, fontSize: 13),
            decoration: finDeco('Valor objetivo (R\$)', icon: Icons.attach_money),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _atual,
            style: TextStyle(color: T.txt, fontSize: 13),
            decoration: finDeco('Valor acumulado (R\$)', icon: Icons.savings_outlined),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 10),
          // Prazo
          GestureDetector(
            onTap: _pickPrazo,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: T.bg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: T.border),
              ),
              child: Row(children: [
                Icon(Icons.calendar_today, color: T.txtMut, size: 16),
                const SizedBox(width: 10),
                Text(
                  _prazo != null
                      ? 'Prazo: ${DateFormat('dd/MM/yyyy').format(_prazo!)}'
                      : 'Prazo (opcional)',
                  style: TextStyle(
                      color: _prazo != null ? T.txt : T.txtMut, fontSize: 13),
                ),
                if (_prazo != null) ...[
                  const Spacer(),
                  GestureDetector(
                    onTap: () => setState(() => _prazo = null),
                    child: Icon(Icons.close, size: 14, color: T.txtMut),
                  ),
                ],
              ]),
            ),
          ),
          const SizedBox(height: 10),
          // Ícone
          DropdownButtonFormField<String>(
            initialValue: _icone,
            dropdownColor: T.surface,
            decoration: finDeco('Icone'),
            style: TextStyle(color: T.txt, fontSize: 13),
            items: _iconesMeta.map((ic) => DropdownMenuItem(
              value: ic['value'],
              child: Row(children: [
                Icon(_metaIcone(ic['value']), size: 15, color: T.accent),
                const SizedBox(width: 8),
                Text(ic['label']!),
              ]),
            )).toList(),
            onChanged: (v) => setState(() => _icone = v!),
          ),
          const SizedBox(height: 10),
          // Status
          DropdownButtonFormField<String>(
            initialValue: _status,
            dropdownColor: T.surface,
            decoration: finDeco('Status'),
            style: TextStyle(color: T.txt, fontSize: 13),
            items: const [
              DropdownMenuItem(value: 'em_andamento', child: Text('Em andamento')),
              DropdownMenuItem(value: 'concluida',    child: Text('Concluida')),
              DropdownMenuItem(value: 'cancelada',    child: Text('Cancelada')),
            ],
            onChanged: (v) => setState(() => _status = v!),
          ),
          const SizedBox(height: 10),
          // Cor
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Cor da meta', style: TextStyle(fontSize: 11, color: T.txtMut)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: _coresMeta.map((cor) {
                final selected = _corHex.toUpperCase() == cor['hex']!.toUpperCase();
                final hexClean = cor['hex']!.replaceFirst('#', '');
                final c = Color(int.tryParse('FF$hexClean', radix: 16) ?? 0xFFD4A847);
                return GestureDetector(
                  onTap: () => setState(() => _corHex = cor['hex']!),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 28, height: 28,
                    decoration: BoxDecoration(
                      color: c, shape: BoxShape.circle,
                      border: Border.all(
                          color: selected ? Colors.white : Colors.transparent, width: 2),
                      boxShadow: selected
                          ? [BoxShadow(color: c.withValues(alpha: 0.6), blurRadius: 6)]
                          : [],
                    ),
                    child: selected
                        ? const Icon(Icons.check, size: 14, color: Colors.white)
                        : null,
                  ),
                );
              }).toList(),
            ),
          ]),
          const SizedBox(height: 10),
          if (supabase.auth.currentUser != null)
            Consumer(builder: (ctx, ref, _) {
              final casal = ref.watch(casalProvider);
              return Column(children: [
                pessoaDropdown(_pessoa, casal, (v) => setState(() => _pessoa = v!)),
                const SizedBox(height: 10),
              ]);
            }),
          const SizedBox(height: 14),
          _GoldFullBtn(
            widget.meta == null ? 'Salvar Meta' : 'Atualizar Meta',
            _salvar, loading: _loading,
          ),
        ]),
      ),
    );
  }

  @override
  void dispose() {
    _nome.dispose(); _desc.dispose();
    _alvo.dispose(); _atual.dispose();
    super.dispose();
  }
}

// Modal Aporte
class _AporteModal extends ConsumerStatefulWidget {
  final bool isGuest;
  final Meta meta;
  final VoidCallback onSaved;
  const _AporteModal({required this.isGuest, required this.meta, required this.onSaved});
  @override
  ConsumerState<_AporteModal> createState() => _AporteModalState();
}

class _AporteModalState extends ConsumerState<_AporteModal> {
  final _valor = TextEditingController();
  String _conta = '';
  bool _loading = false;

  Future<void> _salvar() async {
    final v = double.tryParse(_valor.text.replaceAll(',', '.')) ?? 0;
    if (v <= 0) return;
    final novoAtual = widget.meta.valorAtual + v;
    final novoStatus = novoAtual >= widget.meta.valorAlvo ? 'concluida' : widget.meta.status;
    final atualizado = Meta(
      id:         widget.meta.id,
      nome:       widget.meta.nome,
      descricao:  widget.meta.descricao,
      valorAlvo:  widget.meta.valorAlvo,
      valorAtual: novoAtual,
      prazo:      widget.meta.prazo,
      icone:      widget.meta.icone,
      cor:        widget.meta.cor,
      status:     novoStatus,
    );
    setState(() => _loading = true);
    try {
      if (widget.isGuest) {
        GuestService.atualizarMeta(atualizado);
      } else {
        await ref.read(metasProvider.notifier).atualizar(atualizado);
      }

      // Registra como transação (despesa) para refletir o aporte no histórico.
      final contaEscolhida = _conta.trim().isNotEmpty ? _conta : '';
      final tx = Transacao(
        id:     DateTime.now().millisecondsSinceEpoch.toString(),
        desc:   'Aporte: ${widget.meta.nome}',
        cat:    'Metas',
        tipo:   'despesa',
        conta:  contaEscolhida.isNotEmpty ? contaEscolhida : 'Meta',
        valor:  -v.abs(),
        data:   DateTime.now().toString().split(' ')[0],
        pessoa: 'compartilhado',
      );
      if (widget.isGuest) {
        GuestService.inserirTransacao(tx); // já atualiza saldo local
      } else {
        await ref.read(txsProvider.notifier).adicionar(tx);
        // Debita o saldo da conta escolhida.
        if (contaEscolhida.isNotEmpty) {
          await _svc.atualizarSaldoConta(contaEscolhida, -v.abs());
          ref.read(contasProvider.notifier).aplicarDeltaLocal(contaEscolhida, -v.abs());
        }
      }

      widget.onSaved();
      if (mounted) { Navigator.pop(context); }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro: $e'), backgroundColor: T.red),
        );
      }
    } finally {
      if (mounted) { setState(() => _loading = false); }
    }
  }

  @override
  Widget build(BuildContext context) {
    final kb = MediaQuery.of(context).viewInsets.bottom;
    final cor = widget.meta.corColor;
    final contas = widget.isGuest
        ? GuestService.fetchContas()
        : (ref.watch(contasProvider).whenOrNull(data: (l) => l) ?? const <Conta>[]);
    final contasNomes = contas.map((c) => c.nome).toSet().toList()..sort();
    if (_conta.isEmpty && contasNomes.isNotEmpty) {
      _conta = contasNomes.first;
    }
    return SingleChildScrollView(
      reverse: true,
      child: Container(
        padding: EdgeInsets.fromLTRB(18, 18, 18, 18 + kb),
        decoration: BoxDecoration(
            color: T.surface,
            borderRadius: BorderRadius.all(Radius.circular(20))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Registrar Aporte',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700, color: T.txt)),
                Text(widget.meta.nome,
                    style: TextStyle(fontSize: 11, color: T.txtMut),
                    overflow: TextOverflow.ellipsis),
              ]),
            ),
            IconButton(
              icon: Icon(Icons.close, color: T.txtMut, size: 17),
              onPressed: () => Navigator.pop(context),
            ),
          ]),
          const SizedBox(height: 14),
          // Progresso atual
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: cor.withValues(alpha: 0.2)),
            ),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(brl(widget.meta.valorAtual),
                    style: TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700, color: cor)),
                Text('de ${brl(widget.meta.valorAlvo)}',
                    style: TextStyle(fontSize: 12, color: T.txtMut)),
              ]),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: widget.meta.progresso,
                  backgroundColor: T.border,
                  valueColor: AlwaysStoppedAnimation(cor),
                  minHeight: 5,
                ),
              ),
              const SizedBox(height: 6),
              Text('${widget.meta.percentual.toStringAsFixed(1)}% · Faltam ${brl(widget.meta.valorAlvo - widget.meta.valorAtual)}',
                  style: TextStyle(fontSize: 10, color: T.txtMut)),
            ]),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _valor,
            autofocus: true,
            style: TextStyle(color: T.txt, fontSize: 13),
            decoration: finDeco('Valor do aporte (R\$)', icon: Icons.add_circle_outline),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: contasNomes.isNotEmpty ? _conta : null,
            dropdownColor: T.surface,
            decoration: finDeco('Conta', icon: Icons.account_balance_wallet_outlined),
            style: TextStyle(color: T.txt, fontSize: 13),
            items: contasNomes
                .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                .toList(),
            onChanged: contasNomes.isEmpty ? null : (v) => setState(() => _conta = v ?? ''),
          ),
          const SizedBox(height: 14),
          _GoldFullBtn('Confirmar Aporte', _salvar, loading: _loading),
        ]),
      ),
    );
  }

  @override
  void dispose() { _valor.dispose(); super.dispose(); }
}



// ========================================================
// WIDGETS DE CASAL
// ========================================================

// Dropdown pessoa (usado em vários modais)
Widget pessoaDropdown(String value, CasalInfo casal, void Function(String?) onChange) {
  final nome1 = casal.nome1 ?? 'Pessoa 1';
  final nome2 = casal.nome2 ?? 'Parceiro(a)';
  return DropdownButtonFormField<String>(
    initialValue: value,
    dropdownColor: T.surface,
    decoration: finDeco('Responsável', icon: Icons.people_outline),
    style: TextStyle(color: T.txt, fontSize: 13),
    items: [
      DropdownMenuItem(
        value: 'pessoa1',
        child: Row(children: [
          CircleAvatar(radius: 8, backgroundColor: T.p1,
              child: Text(nome1[0].toUpperCase(), style: const TextStyle(fontSize: 9, color: Colors.white))),
          const SizedBox(width: 8),
          Text(nome1),
        ]),
      ),
      DropdownMenuItem(
        value: 'pessoa2',
        child: Row(children: [
          CircleAvatar(radius: 8, backgroundColor: T.p2,
              child: Text(nome2[0].toUpperCase(), style: const TextStyle(fontSize: 9, color: Colors.white))),
          const SizedBox(width: 8),
          Text(nome2),
        ]),
      ),
      DropdownMenuItem(
        value: 'compartilhado',
        child: Row(children: [
          CircleAvatar(radius: 8, backgroundColor: T.shared,
              child: const Icon(Icons.favorite, size: 9, color: Colors.white)),
          const SizedBox(width: 8),
          const Text('Compartilhado'),
        ]),
      ),
    ],
    onChanged: onChange,
  );
}

// Badge de pessoa
Widget pessoaBadge(String pessoa, CasalInfo casal) {
  final cor  = pessoa == 'pessoa1' ? T.p1 : pessoa == 'pessoa2' ? T.p2 : T.shared;
  final nome1 = casal.nome1 ?? 'P1';
  final nome2 = casal.nome2 ?? 'P2';
  final label = pessoa == 'pessoa1' ? nome1 : pessoa == 'pessoa2' ? nome2 : '❤';
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: cor.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(label,
        style: TextStyle(color: cor, fontSize: 9, fontWeight: FontWeight.w700)),
  );
}

// Header gradiente do casal (usado no topo do dashboard)
class CasalHeader extends ConsumerWidget {
  final String nomeUsuario;
  final bool isGuest;
  final VoidCallback onNova;
  const CasalHeader({super.key, required this.nomeUsuario, required this.isGuest, required this.onNova});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLight  = ref.watch(themeProvider);
    final casal    = ref.watch(casalProvider);
    final nome1    = casal.nome1 ?? nomeUsuario;
    final nome2    = casal.nome2;
    final newBtn = ElevatedButton.icon(
      onPressed: onNova,
      icon: const Icon(Icons.add, size: 14),
      label: const Text('Novo', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
      style: ElevatedButton.styleFrom(
        backgroundColor: isLight ? Colors.white : T.surface,
        foregroundColor: isLight ? T.gradStart : Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        elevation: 0,
      ),
    );

    // Header do casal também no modo escuro
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [T.gradStart, T.gradEnd],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(
          color: T.gradStart.withValues(alpha: 0.3),
          blurRadius: 16, offset: const Offset(0, 6),
        )],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        LayoutBuilder(builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 390;

          if (!isNarrow) {
            return Row(children: [
              const Icon(Icons.favorite, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text('Couple Finance',
                  style: GoogleFonts.playfairDisplay(
                      fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
            ]);
          }

          return Row(children: [
            const Icon(Icons.favorite, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Couple Finance',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.playfairDisplay(
                      fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
            ),
          ]);
        }),
        const SizedBox(height: 12),
        if (nome2 != null && nome2.isNotEmpty) ...[
          LayoutBuilder(builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 460;
            final usersRow = Row(children: [
              Flexible(child: _avatarChip(nome1, T.p1)),
              const SizedBox(width: 8),
              const Icon(Icons.favorite, color: Colors.white54, size: 14),
              const SizedBox(width: 8),
              Flexible(child: _avatarChip(nome2, T.p2)),
            ]);

            if (!isNarrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  usersRow,
                  const SizedBox(height: 8),
                  Align(alignment: Alignment.center, child: newBtn),
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                usersRow,
                const SizedBox(height: 8),
                Align(alignment: Alignment.center, child: newBtn),
              ],
            );
          }),
        ] else ...[
          Text('Olá, $nome1 👋',
              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(isGuest ? 'Modo convidado' : 'Sua vida financeira em um só lugar',
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 8),
          Align(alignment: Alignment.center, child: newBtn),
        ],
      ]),
    );
  }

  Widget _avatarChip(String nome, Color cor) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.2),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(children: [
      CircleAvatar(radius: 10, backgroundColor: cor,
          child: Text(nome[0].toUpperCase(),
              style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w700))),
      const SizedBox(width: 6),
      Text(nome, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
    ]),
  );
}

// Cards de resumo do casal
class CasalSummaryCards extends ConsumerWidget {
  final List<Transacao> txs;
  final List<Conta> contas;
  const CasalSummaryCards({super.key, required this.txs, required this.contas});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Não exibe nada no modo convidado
    if (supabase.auth.currentUser == null) return const SizedBox.shrink();
    final casal   = ref.watch(casalProvider);
    final isLight = ref.watch(themeProvider);
    final nome1   = casal.nome1 ?? 'Pessoa 1';
    final nome2   = casal.nome2;

    if (nome2 == null || nome2.isEmpty) return const SizedBox.shrink();

    double calcSaldo(String p) => contas.where((c) => c.pessoa == p).fold(0, (s, c) => s + c.saldo);
    double calcDesp2(String p)  => txs.where((t) => t.pessoa == p && !t.isReceita).fold(0, (s, t) => s + t.valor.abs());
    double calcRec(String p)   => txs.where((t) => t.pessoa == p && t.isReceita).fold(0, (s, t) => s + t.valor);

    return Column(children: [
      // Card do casal (gradiente)
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [T.gradStart, T.gradEnd],
            begin: Alignment.topLeft, end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.people_outline, color: Colors.white, size: 15),
            const SizedBox(width: 6),
            const Text('Saldo Total do Casal',
                style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            _statCol('Receitas', calcRec('pessoa1') + calcRec('pessoa2') + calcRec('compartilhado'), Colors.white),
            _statCol('Despesas', calcDesp2('pessoa1') + calcDesp2('pessoa2') + calcDesp2('compartilhado'), Colors.white70),
            _statCol('Saldo', (calcRec('pessoa1')+calcRec('pessoa2')+calcRec('compartilhado')) - (calcDesp2('pessoa1')+calcDesp2('pessoa2')+calcDesp2('compartilhado')), Colors.white),
          ]),
        ]),
      ),
      const SizedBox(height: 10),
      // Cards individuais
      Row(children: [
        Expanded(child: _pessoaCard(nome1, 'pessoa1', T.p1, calcSaldo('pessoa1'), calcRec('pessoa1'), calcDesp2('pessoa1'), isLight)),
        const SizedBox(width: 10),
        Expanded(child: _pessoaCard(nome2, 'pessoa2', T.p2, calcSaldo('pessoa2'), calcRec('pessoa2'), calcDesp2('pessoa2'), isLight)),
      ]),
    ]);
  }

  Widget _statCol(String label, double val, Color cor) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: TextStyle(color: cor.withValues(alpha: 0.8), fontSize: 9)),
      const SizedBox(height: 2),
      Text(brl(val), style: TextStyle(color: cor, fontSize: 13, fontWeight: FontWeight.w700)),
    ],
  );

  Widget _pessoaCard(String nome, String pessoa, Color cor, double saldo, double rec, double desp, bool isLight) =>
    Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isLight ? TLight.surface : T.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cor.withValues(alpha: 0.3), width: 1.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(radius: 12, backgroundColor: cor.withValues(alpha: 0.15),
              child: Text(nome[0].toUpperCase(), style: TextStyle(fontSize: 11, color: cor, fontWeight: FontWeight.w700))),
          const SizedBox(width: 7),
          Expanded(child: Text(nome, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: isLight ? TLight.txt : T.txt),
              overflow: TextOverflow.ellipsis)),
        ]),
        const SizedBox(height: 10),
        Text(brl(saldo),
            style: GoogleFonts.playfairDisplay(fontSize: 16, fontWeight: FontWeight.w700, color: cor)),
        const SizedBox(height: 6),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('↑ ${brl(rec)}', style: TextStyle(fontSize: 9, color: isLight ? TLight.green : T.green)),
          Text('↓ ${brl(desp)}', style: TextStyle(fontSize: 9, color: isLight ? TLight.red : T.red)),
        ]),
      ]),
    );
}

// Toggle de tema (botão no AppBar)
class ThemeToggleBtn extends ConsumerWidget {
  const ThemeToggleBtn({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLight = ref.watch(themeProvider);
    return IconButton(
      tooltip: isLight ? 'Tema escuro' : 'Tema casal (claro)',
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: Icon(
          isLight ? Icons.dark_mode_outlined : Icons.favorite_outline,
          key: ValueKey(isLight),
          color: T.accent,
          size: 20,
        ),
      ),
      onPressed: () => ref.read(themeProvider.notifier).toggle(),
    );
  }
}

// ========================================================
// CONFIGURAÇÃO DO CASAL
// ========================================================
class CasalSetupScreen extends ConsumerStatefulWidget {
  final String nomeUsuario;
  const CasalSetupScreen({super.key, required this.nomeUsuario});
  @override
  ConsumerState<CasalSetupScreen> createState() => _CasalSetupState();
}

class _CasalSetupState extends ConsumerState<CasalSetupScreen> {
  // Modo: 'menu' | 'criar' | 'entrar'
  String _modo = 'menu';
  Timer? _casalPollTimer;

  // Criar casal
  String? _codigoCriado;

  // Entrar no casal
  final _codigoCtrl = TextEditingController();

  bool _loading = false;
  String? _erro;
  String? _sucesso;

  @override
  void initState() {
    super.initState();
    // Enquanto estiver na tela de configuração, atualiza periodicamente o vínculo
    // para detectar quando o parceiro entra sem precisar reiniciar o app.
    _casalPollTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!mounted) return;
      ref.read(casalProvider.notifier).recarregar();
    });
  }

  // ── helpers ──────────────────────────────────────────
  String _gerarCodigo() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = DateTime.now().millisecondsSinceEpoch;
    final r = rand % (chars.length * chars.length * chars.length * chars.length * chars.length * chars.length);
    return List.generate(6, (i) => chars[(r ~/ (1 << (i * 5))) % chars.length]).join();
  }

  InputDecoration _deco(String hint, IconData ic) => InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: T.txtMut, fontSize: 13),
    prefixIcon: Icon(ic, color: T.txtMut, size: 18),
    filled: true, fillColor: T.bg,
    border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: T.border)),
    enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: T.border)),
    focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: T.accent)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
  );

  // ── Criar casal ──────────────────────────────────────
  Future<void> _criarCasal() async {
    setState(() { _loading = true; _erro = null; });
    try {
      final uid = supabase.auth.currentUser!.id;

      // Verifica se já tem casal
      final existing = await supabase
          .from('casais')
          .select('id, codigo, nome1')
          .or('user1_id.eq.$uid,user2_id.eq.$uid')
          .maybeSingle();

      if (existing != null) {
        // Já tem casal — atualiza nome1 e mostra o código existente
        final codigo = existing['codigo'] as String;
        await supabase
            .from('casais')
            .update({'nome1': widget.nomeUsuario})
            .eq('id', existing['id']);
        setState(() { _codigoCriado = codigo; _loading = false; });
        await supabase.auth.updateUser(
          UserAttributes(data: {
            'casal_codigo':  codigo,
            'casal_role':    'pessoa1',
            'display_name':  widget.nomeUsuario,
          }),
        );
        return;
      }

      final codigo = _gerarCodigo();
      await supabase.from('casais').insert({
        'user1_id': uid,
        'codigo':   codigo,
        'nome1':    widget.nomeUsuario, // salva o nome junto
      });
      await supabase.auth.updateUser(
        UserAttributes(data: {
          'casal_codigo': codigo,
          'casal_role':   'pessoa1',
          'display_name': widget.nomeUsuario,
        }),
      );
      setState(() => _codigoCriado = codigo);
    } catch (e) {
      setState(() => _erro = 'Erro ao criar casal: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Entrar no casal ──────────────────────────────────
  Future<void> _entrarNoCasal() async {
    // Remove espaços, caracteres invisíveis e força maiúsculas
    final codigo = _codigoCtrl.text
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]'), '');

    if (codigo.length != 6) {
      setState(() => _erro = 'O código deve ter exatamente 6 caracteres. '
          'Você digitou ${codigo.length}: "$codigo"');
      return;
    }
    setState(() { _loading = true; _erro = null; });
    try {
      final uid = supabase.auth.currentUser!.id;

      // Busca case-insensitive usando ilike
      final res = await supabase
          .from('casais')
          .select('id, user1_id, user2_id, codigo, nome1')
          .ilike('codigo', codigo)
          .maybeSingle();

      if (res == null) {
        // Tenta busca direta para debug
        final todos = await supabase
            .from('casais')
            .select('codigo, user1_id')
            .limit(10);
        final codigos = (todos as List).map((r) => r['codigo']).join(', ');
        setState(() => _erro = 'Código "$codigo" não encontrado.\n'
            'Códigos disponíveis no banco: $codigos');
        return;
      }
      if (res['user2_id'] != null && res['user2_id'] != uid) {
        setState(() => _erro = 'Este casal já está completo.');
        return;
      }
      if (res['user1_id'] == uid) {
        setState(() => _erro = 'Este código é o seu próprio casal!');
        return;
      }

      // Busca nome do user1 — tenta nome1 da tabela
      final nomeP1Tabela = res['nome1'] as String?;

      // Se nome1 ainda está vazio, busca na tabela perfis (se existir)
      String nomeP1 = 'Parceiro(a)';
      if (nomeP1Tabela != null && nomeP1Tabela.isNotEmpty) {
        nomeP1 = nomeP1Tabela;
      } else {
        // Tenta buscar na tabela perfis
        try {
          final perfil = await supabase
              .from('perfis')
              .select('nome')
              .eq('user_id', res['user1_id'] as String)
              .maybeSingle();
          if (perfil != null && (perfil['nome'] as String?)?.isNotEmpty == true) {
            nomeP1 = perfil['nome'] as String;
            // Atualiza nome1 no casais para futuras buscas
            await supabase
                .from('casais')
                .update({'nome1': nomeP1})
                .eq('id', res['id']);
          }
        } catch (_) {}
      }

      await supabase
          .from('casais')
          .update({
            'user2_id': uid,
            'nome2': widget.nomeUsuario, // salva nome da pessoa 2 também
          })
          .eq('id', res['id']);

      await supabase.auth.updateUser(
        UserAttributes(data: {
          'casal_codigo': res['codigo'], // usa o código exato do banco
          'casal_role':   'pessoa2',
          'partner_name': nomeP1,
          'display_name': widget.nomeUsuario,
        }),
      );

      ref.read(casalProvider.notifier).update(widget.nomeUsuario, nomeP1);
      setState(() => _sucesso =
          'Casal vinculado! Agora você e $nomeP1 compartilham as finanças. ❤️');
    } catch (e) {
      setState(() => _erro = 'Erro ao entrar no casal: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Desvincular casal ────────────────────────────────
  Future<void> _desvincular() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: T.surface,
        title: Text('Desvincular casal?',
            style: TextStyle(color: T.txt, fontSize: 16)),
        content: Text('Os dados não serão apagados, mas vocês deixarão de compartilhar finanças.',
            style: TextStyle(color: T.txtMut, fontSize: 13)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
              child: Text('Cancelar', style: TextStyle(color: T.txtSec))),
          TextButton(onPressed: () => Navigator.pop(context, true),
              child: Text('Desvincular', style: TextStyle(color: T.red))),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() { _loading = true; _erro = null; });
    try {
      final uid = supabase.auth.currentUser!.id;
      final meta = supabase.auth.currentUser?.userMetadata;
      final role = meta?['casal_role'] as String?;

      if (role == 'pessoa1') {
        // Criador: apaga o casal inteiro
        await supabase.from('casais').delete().eq('user1_id', uid);
      } else {
        // pessoa2: apenas remove seu user2_id
        final codigo = meta?['casal_codigo'] as String?;
        if (codigo != null) {
          await supabase.from('casais')
              .update({'user2_id': null})
              .eq('codigo', codigo);
        }
      }
      await supabase.auth.updateUser(
        UserAttributes(data: {
          'casal_codigo':  null,
          'casal_role':    null,
          'partner_name':  null,
        }),
      );
      ref.read(casalProvider.notifier).update(widget.nomeUsuario, null);
      setState(() { _modo = 'menu'; _codigoCriado = null; _sucesso = null; });
    } catch (e) {
      setState(() => _erro = 'Erro ao desvincular: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── BUILD ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isLight  = ref.watch(themeProvider);
    final casal    = ref.watch(casalProvider);
    final jaVinculado = casal.temParceiro;

    // Modo convidado — não tem conta, não pode configurar casal
    if (supabase.auth.currentUser == null) {
      return Scaffold(
        backgroundColor: T.bg,
        appBar: AppBar(
          backgroundColor: T.surfaceAlt,
          elevation: 0,
          title: Text('Configurar Casal',
              style: GoogleFonts.playfairDisplay(
                  color: T.accent, fontSize: 18, fontWeight: FontWeight.w700)),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: T.border),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.lock_outline, color: T.txtMut, size: 48),
              const SizedBox(height: 16),
              Text('Crie uma conta para usar esta funcionalidade',
                  style: GoogleFonts.playfairDisplay(
                      color: T.txt, fontSize: 18, fontWeight: FontWeight.w700),
                  textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text('O modo convidado não suporta vinculação de casais.',
                  style: TextStyle(color: T.txtMut, fontSize: 13),
                  textAlign: TextAlign.center),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back, size: 16),
                  label: const Text('Voltar',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: T.gradStart,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                ),
              ),
            ]),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: T.bg,
      appBar: AppBar(
        backgroundColor: T.surfaceAlt,
        elevation: 0,
        leading: _modo != 'menu'
            ? IconButton(
                icon: Icon(Icons.arrow_back, color: T.txt),
                onPressed: () => setState(() { _modo = 'menu'; _erro = null; _codigoCriado = null; }),
              )
            : null,
        title: Text('Configurar Casal',
            style: GoogleFonts.playfairDisplay(
                color: T.accent, fontSize: 18, fontWeight: FontWeight.w700)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: T.border),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(mainAxisSize: MainAxisSize.min, children: [

              // ── Header gradiente ──
              if (isLight)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        colors: [T.gradStart, T.gradEnd],
                        begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(children: [
                    const Icon(Icons.favorite, color: Colors.white, size: 36),
                    const SizedBox(height: 8),
                    Text('Finanças do Casal',
                        style: GoogleFonts.playfairDisplay(
                            color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    const Text('Gerencie as finanças juntos em tempo real',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                        textAlign: TextAlign.center),
                  ]),
                ),

              // ── Card "você" ──
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: T.surface, borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: T.p1.withValues(alpha: 0.4)),
                ),
                child: Row(children: [
                  CircleAvatar(radius: 18, backgroundColor: T.p1.withValues(alpha: 0.15),
                      child: Text(widget.nomeUsuario[0].toUpperCase(),
                          style: TextStyle(color: T.p1, fontWeight: FontWeight.w700))),
                  const SizedBox(width: 12),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(widget.nomeUsuario,
                        style: TextStyle(color: T.txt, fontWeight: FontWeight.w700, fontSize: 14)),
                    Text('Você', style: TextStyle(color: T.txtMut, fontSize: 11)),
                  ]),
                  const Spacer(),
                  if (jaVinculado)
                    Row(children: [
                      Icon(Icons.favorite, color: T.p2, size: 14),
                      const SizedBox(width: 6),
                      CircleAvatar(radius: 18, backgroundColor: T.p2.withValues(alpha: 0.15),
                          child: Text((casal.nome2 ?? '?')[0].toUpperCase(),
                              style: TextStyle(color: T.p2, fontWeight: FontWeight.w700))),
                      const SizedBox(width: 8),
                      Text(casal.nome2 ?? '',
                          style: TextStyle(color: T.txt, fontWeight: FontWeight.w700, fontSize: 14)),
                    ]),
                ]),
              ),

              // ── Já vinculado ──
              if (jaVinculado) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: T.green.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: T.green.withValues(alpha: 0.3)),
                  ),
                  child: Column(children: [
                    Row(children: [
                      Icon(Icons.check_circle, color: T.green, size: 18),
                      const SizedBox(width: 8),
                      Text('Casal vinculado!',
                          style: TextStyle(color: T.green, fontWeight: FontWeight.w700, fontSize: 14)),
                    ]),
                    const SizedBox(height: 8),
                    Text('Você e ${casal.nome2} já compartilham todas as finanças.',
                        style: TextStyle(color: T.txtSec, fontSize: 12)),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _loading ? null : _desvincular,
                        icon: Icon(Icons.link_off, size: 14, color: T.red),
                        label: Text('Desvincular casal',
                            style: TextStyle(color: T.red, fontSize: 12, fontWeight: FontWeight.w600)),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: T.red.withValues(alpha: 0.4)),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ]),
                ),
              ]

              // ── Menu inicial ──
              else if (_modo == 'menu') ...[
                _menuCard(
                  icon: Icons.add_circle_outline,
                  cor: T.p1,
                  titulo: 'Criar um casal',
                  subtitulo: 'Gere um código e compartilhe com seu parceiro(a)',
                  onTap: () async {
                    setState(() => _modo = 'criar');
                    await _criarCasal();
                  },
                ),
                const SizedBox(height: 10),
                _menuCard(
                  icon: Icons.group_add_outlined,
                  cor: T.p2,
                  titulo: 'Entrar num casal',
                  subtitulo: 'Digite o código que seu parceiro(a) gerou',
                  onTap: () => setState(() => _modo = 'entrar'),
                ),
              ]

              // ── Modo criar ──
              else if (_modo == 'criar') ...[
                if (_loading)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 30),
                    child: Column(children: [
                      CircularProgressIndicator(color: T.accent),
                      const SizedBox(height: 14),
                      Text('Gerando código...', style: TextStyle(color: T.txtMut, fontSize: 13)),
                    ]),
                  )
                else if (_codigoCriado != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: T.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: T.p1.withValues(alpha: 0.4)),
                    ),
                    child: Column(children: [
                      Icon(Icons.celebration_outlined, color: T.p1, size: 36),
                      const SizedBox(height: 12),
                      Text('Casal criado!',
                          style: GoogleFonts.playfairDisplay(
                              color: T.txt, fontSize: 20, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Text('Compartilhe este código com seu parceiro(a):',
                          style: TextStyle(color: T.txtMut, fontSize: 12),
                          textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      // Código em destaque
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                              colors: [T.p1, T.p2],
                              begin: Alignment.centerLeft, end: Alignment.centerRight),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(_codigoCriado!,
                            style: GoogleFonts.playfairDisplay(
                                color: Colors.white, fontSize: 32,
                                fontWeight: FontWeight.w700, letterSpacing: 8)),
                      ),
                      const SizedBox(height: 14),
                      // Copiar código
                      OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: _codigoCriado!));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Código copiado!'),
                              backgroundColor: T.green,
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                        icon: Icon(Icons.copy, size: 14, color: T.p1),
                        label: Text('Copiar código',
                            style: TextStyle(color: T.p1, fontSize: 12, fontWeight: FontWeight.w600)),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: T.p1.withValues(alpha: 0.5)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => HomeScreen(
                                nomeUsuario: widget.nomeUsuario,
                                isGuest: false,
                                allowPartialExplore: true,
                              ),
                            ),
                          );
                        },
                        icon: Icon(Icons.explore_outlined, size: 14, color: T.p1),
                        label: Text(
                          'Explorar app enquanto aguarda',
                          style: TextStyle(color: T.p1, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('O parceiro(a) deve ir em "Configurar Casal" → "Entrar num casal" e digitar este código.',
                          style: TextStyle(color: T.txtMut, fontSize: 11),
                          textAlign: TextAlign.center),
                    ]),
                  ),
                ],
              ]

              // ── Modo entrar ──
              else if (_modo == 'entrar') ...[
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: T.surface, borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: T.border),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Icon(Icons.group_add_outlined, color: T.p2, size: 18),
                      const SizedBox(width: 8),
                      Text('Digite o código do casal',
                          style: TextStyle(color: T.txt, fontWeight: FontWeight.w600, fontSize: 14)),
                    ]),
                    const SizedBox(height: 6),
                    Text('Peça ao seu parceiro(a) o código de 6 caracteres que ele(a) gerou.',
                        style: TextStyle(color: T.txtMut, fontSize: 11)),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _codigoCtrl,
                      autofocus: true,
                      style: TextStyle(
                          color: T.txt, fontSize: 22,
                          fontWeight: FontWeight.w700, letterSpacing: 6),
                      textCapitalization: TextCapitalization.characters,
                      maxLength: 6,
                      textAlign: TextAlign.center,
                      decoration: _deco('ABC123', Icons.vpn_key_outlined).copyWith(
                        counterText: '',
                      ),
                      onSubmitted: (_) => _entrarNoCasal(),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _loading ? null : _entrarNoCasal,
                        icon: _loading
                            ? const SizedBox(width: 14, height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : Icon(Icons.favorite, size: 14, color: Colors.white),
                        label: const Text('Entrar no casal',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: T.gradEnd,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ]),
                ),
              ],

              // ── Erro / Sucesso ──
              if (_erro != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: T.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: T.red.withValues(alpha: 0.3)),
                  ),
                  child: Row(children: [
                    Icon(Icons.error_outline, color: T.red, size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_erro!, style: TextStyle(color: T.red, fontSize: 12))),
                  ]),
                ),
              ],
              if (_sucesso != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: T.green.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: T.green.withValues(alpha: 0.3)),
                  ),
                  child: Row(children: [
                    Icon(Icons.favorite, color: T.green, size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_sucesso!, style: TextStyle(color: T.green, fontSize: 12))),
                  ]),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(
                          builder: (_) => HomeScreen(
                            nomeUsuario: widget.nomeUsuario,
                            isGuest: false,
                          ),
                        ),
                        (route) => false,
                      );
                    },
                    icon: const Icon(Icons.arrow_forward, size: 16),
                    label: const Text(
                      'Continuar',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: T.accent,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                  ),
                ),
              ],

            ]),
          ),
        ),
      ),
    );
  }

  Widget _menuCard({
    required IconData icon,
    required Color cor,
    required String titulo,
    required String subtitulo,
    required VoidCallback onTap,
  }) =>
    GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: T.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: cor.withValues(alpha: 0.3)),
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: cor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: cor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titulo,
                style: TextStyle(color: T.txt, fontWeight: FontWeight.w700, fontSize: 14)),
            const SizedBox(height: 2),
            Text(subtitulo,
                style: TextStyle(color: T.txtMut, fontSize: 11)),
          ])),
          Icon(Icons.arrow_forward_ios, color: T.txtMut, size: 14),
        ]),
      ),
    );

  @override
  void dispose() {
    _casalPollTimer?.cancel();
    _codigoCtrl.dispose();
    super.dispose();
  }
}


class HomeScreen extends ConsumerStatefulWidget {
  final String nomeUsuario;
  final bool isGuest;
  final bool allowPartialExplore;
  const HomeScreen({
    super.key,
    required this.nomeUsuario,
    required this.isGuest,
    this.allowPartialExplore = false,
  });
  @override
  ConsumerState<HomeScreen> createState() => _HomeState();
}

class _HomeState extends ConsumerState<HomeScreen> {
  int _tab = 0;

  bool get _casalCompleto {
    if (widget.allowPartialExplore) return true;
    final user = supabase.auth.currentUser;
    if (widget.isGuest || user == null) return true;
    final meta = user.userMetadata;
    final codigo = (meta?['casal_codigo'] ?? '').toString().trim();
    final parceiro = (meta?['partner_name'] ?? '').toString().trim();
    return codigo.isNotEmpty && parceiro.isNotEmpty;
  }

  int get _pendentes {
    if (widget.isGuest) {
      return GuestService.fetchLembretes().where((l) => l.status != 'pago').length;
    }
    final s = ref.watch(lembretesProvider);
    return s.whenOrNull(data: (list) => list.where((l) => l.status != 'pago').length) ?? 0;
  }

  void _abrirModal() => showDialog(
    context: context,
    barrierDismissible: true,
    builder: (_) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: NovaTransacaoModal(isGuest: widget.isGuest),
      ),
    ),
  ).then((_) {
    if (widget.isGuest && mounted) setState(() {});
  });

  @override
  Widget build(BuildContext context) {
    final isLight = ref.watch(themeProvider);
    T.apply(isLight);
    if (!_casalCompleto) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => CasalSetupScreen(nomeUsuario: widget.nomeUsuario),
          ),
        );
      });
      return const SizedBox.shrink();
    }
    final pages = [
      DashboardScreen(
          nomeUsuario: widget.nomeUsuario, isGuest: widget.isGuest,
          onNova: _abrirModal, onVerTodas: () => setState(() => _tab = 1)),
      TransacoesScreen(onAdd: _abrirModal, isGuest: widget.isGuest),
      LembretesScreen(isGuest: widget.isGuest),
      MetasScreen(isGuest: widget.isGuest),
      OrcamentoScreen(isGuest: widget.isGuest),
      ContasScreen(isGuest: widget.isGuest),
    ];

    return Scaffold(
      backgroundColor: T.bg,
      appBar: AppBar(
        backgroundColor: T.surfaceAlt,
        elevation: 0,
        titleSpacing: 12,
        title: Builder(builder: (context) {
          final isCompact = MediaQuery.of(context).size.width < 390;
          return Row(children: [
            Text('❤️',
                style: TextStyle(color: T.accent, fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isCompact ? 'CF' : 'Couple Finance',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.playfairDisplay(
                  color: T.accent,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ]);
        }),
        actions: [
          if (widget.isGuest)
            Padding(padding: EdgeInsets.only(right: 4), child: Center(child: Bdg('Convidado', T.yellow))),
          if (!widget.isGuest && widget.allowPartialExplore)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Center(child: Bdg('Aguardando parceiro', T.p1)),
            ),
          if (_pendentes > 0 && !widget.isGuest)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Center(child: Bdg('$_pendentes pendentes', T.red)),
            ),
          if (!widget.isGuest)
            IconButton(
              tooltip: 'Configurar casal',
              icon: Icon(Icons.people_outline, color: T.accent, size: 20),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => CasalSetupScreen(nomeUsuario: widget.nomeUsuario))),
            ),
          const ThemeToggleBtn(),
          IconButton(icon: Icon(Icons.add, color: T.accent), onPressed: _abrirModal),
          IconButton(
            icon: Icon(Icons.logout_outlined, color: T.txtMut, size: 18),
            tooltip: widget.isGuest ? 'Sair do modo convidado' : 'Sair',
            onPressed: () async {
              if (widget.isGuest) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              } else {
                await supabase.auth.signOut();
                if (context.mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                }
              }
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: T.border),
        ),
      ),
      body: SafeArea(bottom: false, child: pages[_tab]),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: T.border))),
        child: BottomNavigationBar(
          currentIndex: _tab,
          onTap: (i) => setState(() => _tab = i),
          backgroundColor: T.surfaceAlt,
          selectedItemColor: T.accent,
          unselectedItemColor: T.txtMut,
          selectedLabelStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700),
          unselectedLabelStyle: const TextStyle(fontSize: 9),
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          items: [
            const BottomNavigationBarItem(
                icon: Icon(Icons.dashboard_outlined, size: 19),
                activeIcon: Icon(Icons.dashboard, size: 19),
                label: 'Dashboard'),
            const BottomNavigationBarItem(
                icon: Icon(Icons.swap_vert_outlined, size: 19),
                activeIcon: Icon(Icons.swap_vert, size: 19),
                label: 'Transações'),
            BottomNavigationBarItem(
              icon: Badge(
                isLabelVisible: _pendentes > 0,
                label: Text('$_pendentes', style: const TextStyle(fontSize: 8)),
                child: const Icon(Icons.notifications_outlined, size: 19),
              ),
              activeIcon: const Icon(Icons.notifications, size: 19),
              label: 'Lembretes',
            ),
            const BottomNavigationBarItem(
                icon: Icon(Icons.flag_outlined, size: 19),
                activeIcon: Icon(Icons.flag, size: 19),
                label: 'Metas'),
            const BottomNavigationBarItem(
                icon: Icon(Icons.track_changes_outlined, size: 19),
                activeIcon: Icon(Icons.track_changes, size: 19),
                label: 'Orçamento'),
            const BottomNavigationBarItem(
                icon: Icon(Icons.account_balance_wallet_outlined, size: 19),
                activeIcon: Icon(Icons.account_balance_wallet, size: 19),
                label: 'Contas'),
          ],
        ),
      ),
    );
  }

}

// ========================================================
// MAIN
// ========================================================
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  await Supabase.initialize(url: _supabaseUrl, anonKey: _supabaseAnonKey);

  // Carrega dados do modo convidado salvos localmente
  await GuestService.carregar();

  runApp(const ProviderScope(child: FinFlowApp()));
}

class FinFlowApp extends ConsumerStatefulWidget {
  const FinFlowApp({super.key});

  @override
  ConsumerState<FinFlowApp> createState() => _FinFlowAppState();
}

class _FinFlowAppState extends ConsumerState<FinFlowApp> {
  StreamSubscription<AuthState>? _authSub;
  String? _lastUid;

  void _resetUserScopedState() {
    _svc.clearSessionCache();
    ref.invalidate(casalProvider);
    ref.invalidate(txsProvider);
    ref.invalidate(lembretesProvider);
    ref.invalidate(contasProvider);
    ref.invalidate(orcamentosProvider);
    ref.invalidate(metasProvider);
  }

  @override
  void initState() {
    super.initState();
    _lastUid = supabase.auth.currentUser?.id;
    _authSub = supabase.auth.onAuthStateChange.listen((authState) {
      final newUid = authState.session?.user.id;
      if (newUid != _lastUid) {
        _lastUid = newUid;
        _resetUserScopedState();
      }
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ref = this.ref;
    final isLight = ref.watch(themeProvider);
    T.apply(isLight);
    return MaterialApp(
      title: 'Couple Finance',
      debugShowCheckedModeBanner: false,
      theme: isLight
          ? ThemeData(
              scaffoldBackgroundColor: TLight.bg,
              colorScheme: ColorScheme.light(
                  surface: TLight.surface, primary: TLight.accent),
              textTheme: GoogleFonts.dmSansTextTheme(
                  TextTheme(bodyMedium: TextStyle(color: TLight.txt))),
            )
          : ThemeData(
              scaffoldBackgroundColor: TDark.bg,
              colorScheme: const ColorScheme.dark(
                  surface: TDark.surface, primary: TDark.accent),
              textTheme: GoogleFonts.dmSansTextTheme(
                  const TextTheme(bodyMedium: TextStyle(color: TDark.txt))),
            ),
      home: const SplashScreen(),
    );
  }
}