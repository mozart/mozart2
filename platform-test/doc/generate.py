#!/usr/bin/env python3
"""Generate platform tests from the Mozart 1.4 documentation.

Reads the SGML sources in doc/mozart-1.4 and writes, in this directory:

  api_surface.oz   every documented procedure, value, class method and base
                   environment variable exists, with the documented arity
  api_tk.oz        the same for Tk and TkTools (needs a display, not run by
                   ctest)
  properties.oz    every documented property exists
  examples.oz      documented examples give the documented results

Known differences between Mozart2 and the documentation are listed in
known-gaps.txt; annotations of the examples are in examples.txt.  See
README.md.

Usage, from anywhere:
  python3 platform-test/doc/generate.py           # write the files
  python3 platform-test/doc/generate.py --check   # fail if they are stale
  python3 platform-test/doc/generate.py --list    # print what was extracted
"""

import argparse
import fnmatch
import html
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..'))
DOCDIR = os.path.join(ROOT, 'doc', 'mozart-1.4')
GAPS = os.path.join(HERE, 'known-gaps.txt')
EXAMPLES = os.path.join(HERE, 'examples.txt')

# Documentation chapters that describe the base environment; the modules of
# the other chapters (system/) are loaded from x-oz://system/<Module>.ozf.
BASE_DIR = 'base'
SYSTEM_DIR = 'system'
# Modules that need a graphical display; their tests go to api_tk.oz.
TK_MODULES = {'Tk', 'TkTools'}


# --------------------------------------------------------------------------
# SGML extraction
# --------------------------------------------------------------------------

def clean(s):
    """SGML fragment to plain text (for messages only)."""
    s = re.sub(r'<<<?(.*?)>>>?',
               lambda m: m.group(1).replace('<', '\x01').replace('>', '\x02'),
               s, flags=re.S)
    s = s.replace('&lt;', '<').replace('&gt;', '>').replace('&amp;', '&')
    s = s.replace('&nbsp;', ' ')
    s = re.sub(r'<[^<>]*>', ' ', s)
    s = re.sub(r'\s+', ' ', s).strip()
    return s.replace('\x01', '<').replace('\x02', '>')


def unescape(s):
    s = s.replace('&nbsp;', ' ').replace('&ellipsis;', '...')
    return html.unescape(s)


def lineno(txt, pos):
    return txt.count('\n', 0, pos) + 1


class Entry:
    """A documented procedure ('proc'), value ('value') or method."""

    def __init__(self, kind, module, path, arity, where, synopsis,
                 alias=None, cls=None):
        self.kind = kind          # 'proc' | 'value' | 'method'
        self.module = module      # e.g. 'OS'
        self.path = path          # feature path, e.g. ['base', 'one']
        self.arities = {arity} if arity is not None else set()
        self.where = where        # 'system/os.sgml:130'
        self.synopsis = synopsis
        self.alias = alias        # base environment variable, e.g. 'Adjoin'
        self.cls = cls            # for methods: class path, e.g. ['file']

    @property
    def name(self):
        if self.kind == 'method':
            if self.cls == [self.module]:
                return self.module + '::' + self.path[0]
            return '.'.join([self.module] + self.cls) + '::' + self.path[0]
        return '.'.join([self.module] + self.path)


def parse_args(body):
    """Arguments of a synopsis call: ?+{X} ?_{X} ??{X} ?*{X} $X X ..."""
    return re.findall(r'\?.\{[^}]*\}|\$\w+|\{[^{}]*\}|[^\s{}]+', body)


SYNOPSIS_CALL = re.compile(
    r"\{\s*([A-Z][A-Za-z0-9]*)((?:\.(?:'[^']*'|[a-z][A-Za-z0-9]*))+)")
VALUE_LINE = re.compile(
    r'(?m)^\s*(?:<<<?)?\s*([A-Z][A-Za-z0-9]*)\.([a-z][A-Za-z0-9.]*)\s*'
    r'(?:>>>?)?\s*$')
TITLE = re.compile(r'(?is)<title>(.*?)</title>|<title/([^/]*)/')
# Section titles naming the class whose methods they document.
CLASS_TITLE = re.compile(
    r'(Open\.\w+|Module\.manager|Search\.object|BaseObject)')
# Sections of tk.sgml and the Tk class whose methods they document.
TK_SECTIONS = {
    'Action Widgets': ['button'], 'Toplevel Widgets': ['toplevel'],
    'No-Action Widgets': ['label'], 'Tags And Marks': ['textTag'],
    'Images': ['image'], 'Fonts': ['font'], 'Variables': ['variable'],
    'Menu Entries': ['menuentry', 'command'], 'Listeners': ['listener'],
}


def split_feature(f):
    return [c[1:-1].replace('\\\\', '\\').replace("\\'", "'")
            if c.startswith("'") else c
            for c in re.findall(r"'(?:[^'\\]|\\.)*'|[^.']+", f)]


def parse_file(rel, txt):
    entries = []
    starts = [m.start() for m in re.finditer(r'(?i)<entry\b', txt)]
    titles = [(m.start(), clean(m.group(1) or m.group(2)))
              for m in TITLE.finditer(txt)]
    for i, st in enumerate(starts):
        end = starts[i + 1] if i + 1 < len(starts) else len(txt)
        part = txt[st:end]
        part = re.split(r'(?i)</list>|<section|<chapter', part)[0]
        m = re.search(r'(?is)<synopsis[>/](.*?)(<item[>/]|$)', part)
        if not m:
            continue
        syn = unescape(m.group(1))
        where = '%s:%d' % (rel, lineno(txt, st))
        section = ([t for (o, t) in titles if o < st] or [''])[-1]
        hm = re.match(r'(?s)<[Ee]ntry>\s*[^<]*<[Ss]pan class=index/<<([A-Z]\w*)>>/',
                      part)
        alias = hm.group(1) if hm else None
        synopsis = clean(m.group(1))[:160]

        calls = []
        for cm in SYNOPSIS_CALL.finditer(syn):
            j, depth = cm.end(), 1
            while j < len(syn) and depth:
                depth += {'{': 1, '}': -1}.get(syn[j], 0)
                j += 1
            calls.append((cm.group(1), split_feature(cm.group(2)[1:]),
                          len(parse_args(syn[cm.end():j - 1]))))
        if calls:
            for mod, path, arity in calls:
                entries.append(Entry('proc', mod, path, arity, where,
                                     synopsis, alias=alias))
            continue
        values = VALUE_LINE.findall(syn)
        if values:
            for mod, feat in values:
                entries.append(Entry('value', mod, feat.split('.'), None,
                                     where, synopsis))
            continue
        # Methods: meth(...) in a <code display> or << >>.
        names = set(re.findall(r'(?m)^\s*([a-z][A-Za-z0-9]*)\s*\(', syn))
        names |= set(re.findall(r'<<<?\s*([a-z][A-Za-z0-9]*)\s*(?:\(|>>)',
                                syn))
        if rel.endswith('tk.sgml'):
            cls = TK_SECTIONS.get(section)
            mod = 'Tk'
        else:
            cm = CLASS_TITLE.search(section)
            if 'Repeater' in section:
                mod, cls = 'Time', ['repeat']
            elif cm:
                parts = cm.group(1).split('.')
                if len(parts) == 1:
                    # A class in the base environment, not in a module.
                    mod, cls = None, parts
                else:
                    mod, cls = parts[0], parts[1:]
            else:
                cls = None
        if cls is None:
            continue
        for n in sorted(names):
            entries.append(Entry('method', mod, [n], None, where, synopsis,
                                 cls=cls))
    return entries


def parse_properties(rel, txt):
    """Rows of the property tables of property.sgml: (key, where)."""
    titles = [(m.start(), m.group(1)) for m in
              re.finditer(r'<Title/[^\n]*?(?:<<([a-zA-Z.]+)>>)?/\n', txt)]
    out = []
    for r in re.finditer(r'<Tr>\s*<Td/<<([A-Za-z.]+)>>/', txt):
        group = [g for (o, g) in titles if o < r.start()][-1]
        key = r.group(1)
        if group and group != 'Property' and ('.' not in key or
                                              group == 'limits'):
            key = group + '.' + key
        out.append((key, '%s:%d' % (rel, lineno(txt, r.start()))))
    return out


class Example:
    def __init__(self, where, code, expect):
        self.where = where
        self.code = code
        self.expect = expect      # documented result, or None


RESULT = re.compile(
    r'(?s)\s*(?:yields|returns|evaluates to|results in|reduces to)\s+'
    r'(?:as output\s+)?(?:the\s+(?:record|list|tuple|string|atom|integer|'
    r'value|float)\s+)?(?:as output\s+)?<<(.*?)>>')


def parse_examples(rel, txt):
    out = []
    for m in re.finditer(r'<<<(.*?)>>>', txt, re.S):
        if re.search(r'(?i)<synopsis[>/]\s*$', txt[max(0, m.start() - 30):
                                                    m.start()]):
            continue
        code = unescape(m.group(1)).strip()
        rm = RESULT.match(txt[m.end():m.end() + 400])
        expect = unescape(rm.group(1)).strip() if rm else None
        out.append(Example('%s:%d' % (rel, lineno(txt, m.start())), code,
                           expect))
    return out


def extract():
    entries, props, examples = [], [], []
    for d in (BASE_DIR, SYSTEM_DIR):
        for fn in sorted(os.listdir(os.path.join(DOCDIR, d))):
            if not fn.endswith('.sgml'):
                continue
            rel = d + '/' + fn
            with open(os.path.join(DOCDIR, d, fn), encoding='latin-1') as f:
                txt = f.read()
            if fn == 'infix.sgml':
                # Expansions of the infix operators, not API entries.
                file_entries = []
            else:
                file_entries = parse_file(rel, txt)
            for e in file_entries:
                if e.module is None:
                    e.module = e.cls[0]
                e.base = d == BASE_DIR
            entries += file_entries
            if fn == 'property.sgml':
                props += parse_properties(rel, txt)
            examples += parse_examples(rel, txt)
    # Merge entries documented more than once (several arities).
    merged = {}
    for e in entries:
        if e.module == 'R':        # a variable named R in recordc.sgml
            continue
        key = (e.kind, e.name)
        if key in merged:
            merged[key].arities |= e.arities
        else:
            merged[key] = e
    # Base environment variables (aliases) documented with an entry.
    return list(merged.values()), props, examples


# --------------------------------------------------------------------------
# known-gaps.txt
# --------------------------------------------------------------------------

STATUSES = {'missing', 'unsupported', 'unsupported-pending', 'skip',
            'erratum'}


class Gap:
    def __init__(self, item, status, args, reason, line):
        self.item, self.status, self.args = item, status, args
        self.reason, self.line = reason, line
        self.used = False


def read_gaps():
    gaps = []
    with open(GAPS, encoding='utf-8') as f:
        for n, line in enumerate(f, 1):
            line = line.split('#', 1)[0].strip()
            if not line:
                continue
            m = re.match(r'(\S+)\s+(\S+)((?:\s+\w+=\S+)*)\s*(?::\s*(.*))?$',
                         line)
            if not m or m.group(2) not in STATUSES:
                sys.exit('%s:%d: cannot parse: %s' % (GAPS, n, line))
            args = dict(a.split('=', 1) for a in m.group(3).split())
            gaps.append(Gap(m.group(1), m.group(2), args,
                            (m.group(4) or '').strip(), n))
    return gaps


def find_gap(gaps, item):
    for g in gaps:
        if g.item == item:
            g.used = True
            return g
    for g in gaps:
        if any(c in g.item for c in '*?[') and fnmatch.fnmatchcase(item,
                                                                  g.item):
            g.used = True
            return g
    return None


# --------------------------------------------------------------------------
# examples.txt
# --------------------------------------------------------------------------

def read_example_notes():
    """Blocks of the form

        [base/records.sgml:129]
        skip: reason
        xfail: reason
        code: Oz expression           (may continue on indented lines)
        expect: Oz expression
    """
    notes, cur = {}, None
    key = None
    with open(EXAMPLES, encoding='utf-8') as f:
        for n, raw in enumerate(f, 1):
            line = raw.rstrip('\n')
            if line.startswith('#') or not line.strip():
                key = None
                continue
            m = re.match(r'\[(.+)\]\s*$', line)
            if m:
                cur = notes.setdefault(m.group(1), {'line': n})
                key = None
                continue
            m = re.match(r'(skip|xfail|code|expect):\s?(.*)$', line)
            if m and cur is not None:
                key = m.group(1)
                cur[key] = m.group(2)
                continue
            if key in ('code', 'expect') and line.startswith((' ', '\t')):
                cur[key] += '\n' + line.strip()
                continue
            sys.exit('%s:%d: cannot parse: %s' % (EXAMPLES, n, line))
    return notes


# --------------------------------------------------------------------------
# Oz output
# --------------------------------------------------------------------------

def oz_atom(s):
    if re.match(r'^[a-z][A-Za-z0-9_]*$', s) and s not in OZ_KEYWORDS:
        return s
    return "'" + s.replace('\\', '\\\\').replace("'", "\\'") + "'"


def oz_string(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"') \
        .replace('\n', '\\n') + '"'


OZ_KEYWORDS = set('''andthen at attr case catch choice class cond declare
define dis div do else elsecase elseif elseof end export fail false feat
finally for from fun functor if import in local lock meth mod not of or
orelse prepare proc prop raise require self skip then thread true try unit
'''.split())

HEADER = '''%%% GENERATED by platform-test/doc/generate.py from doc/mozart-1.4.
%%% Do not edit: edit known-gaps.txt or examples.txt and run the generator.
'''

HELPERS = '''   Missing = {NewName}
   %% Raise api(Msg) to fail a test with a readable message
   proc {Fail Msg} raise api(Msg) end end
   %% Follow a path of features; Missing if one is absent
   fun {Lookup X Path}
      case Path of nil then X
      [] F|Fr then
         if {IsRecord X} andthen {HasFeature X F} then {Lookup X.F Fr}
         else Missing end
      end
   end
   fun {PathVS Path}
      {FoldL Path.2 fun {$ A F} A#'.'#F end Path.1}
   end
   %% Modules, linked when a test needs them
   Linked = {NewDictionary}
   fun {GetModule M}
      if {Dictionary.member Linked M} then {Dictionary.get Linked M}
      else
         R = try [X] = {Module.link ['x-oz://system/'#M#'.ozf']} in
                {Wait X} ok(X)
             catch E then exc(E) end
      in
         {Dictionary.put Linked M R}
         R
      end
   end
   fun {Mod Base M}
      if {HasFeature Base M} then Base.M
      else
         case {GetModule M} of ok(X) then X
         [] exc(E) then {Fail 'module '#M#' cannot be linked: '#
                            {Value.toVirtualString E 4 8}} unit
         end
      end
   end
   proc {CheckProc Base M Path Arities}
      X = {Lookup {Mod Base M} Path}
   in
      if X == Missing then {Fail M#'.'#{PathVS Path}#' is missing'}
      elseif {Not {IsDet X}} then
         {Fail M#'.'#{PathVS Path}#' is an unbound variable'}
      elseif {Not {IsProcedure X}} then
         {Fail M#'.'#{PathVS Path}#' is not a procedure'}
      elseif {Not {Member {Procedure.arity X} Arities}} then
         {Fail M#'.'#{PathVS Path}#' has arity '#{Procedure.arity X}#
          ', documented: '#{Value.toVirtualString Arities 2 10}}
      end
   end
   proc {CheckValue Base M Path}
      if {Lookup {Mod Base M} Path} == Missing then
         {Fail M#'.'#{PathVS Path}#' is missing'}
      end
   end
   proc {CheckAbsent Base M Path}
      if {Lookup {Mod Base M} Path} \\= Missing then
         {Fail M#'.'#{PathVS Path}#' exists but is listed as unsupported'}
      end
   end
   OoMeth = {Boot_Name.newUnique ooMeth}
   proc {CheckMethod Base M ClassPath Meth}
      C = {Lookup {Mod Base M} ClassPath}
   in
      if C == Missing then {Fail 'class '#M#'.'#{PathVS ClassPath}#' is missing'}
      elseif {Not {IsClass C}} then
         {Fail M#'.'#{PathVS ClassPath}#' is not a class'}
      elseif {Not {HasFeature C.OoMeth Meth}} then
         {Fail 'class '#M#'.'#{PathVS ClassPath}#' has no method '#Meth}
      end
   end
   %% An unsupported module must say so when it is linked
   fun {Mentions X L D}
      D > 0 andthen {IsRecord X} andthen
      ({Label X} == L orelse
       {Some {Record.toList X} fun {$ Y} {Mentions Y L D-1} end})
   end
   proc {CheckUnsupported M}
      case {GetModule M} of ok(_) then
         {Fail 'module '#M#' can be linked but is listed as unsupported'}
      [] exc(E) then
         if {Not {Mentions E notSupported 6}} then
            {Fail 'linking '#M#' should raise a notSupported error, not '#
             {Value.toVirtualString E 4 8}}
         end
      end
   end
   %% Base environment variables, checked with the compiler
   proc {CheckVariable V}
      try
         {Wait {Compiler.evalExpression V env() _}}
      catch E then
         {Fail 'base environment variable '#V#' is missing: '#
          {Value.toVirtualString E 3 5}}
      end
   end
'''


def test_record(label, body, keys, xfail=None, timeout=None):
    s = '      %s(proc {$}\n%s\n         end\n         keys:[%s]' % (
        oz_atom(label), body, ' '.join(oz_atom(k) for k in keys))
    if xfail:
        s += '\n         xfail:%s' % oz_string(xfail)
    if timeout:
        s += '\n         timeout:%d' % timeout
    return s + ')'


def functor(name, imports, tests, helpers=HELPERS, extra=''):
    require = ''
    if helpers == HELPERS:
        require = '\nrequire\n   Boot_Name at \'x-oz://boot/Name\''
        # Not every file uses every helper
        extra += ('   _ = [CheckProc CheckValue CheckAbsent CheckMethod\n'
                  '        CheckUnsupported CheckVariable]\n')
    return (HEADER + '\nfunctor\nimport\n   ' + '\n   '.join(imports) +
            require + '\n' +
            'export\n   Return\ndefine\n' + helpers + extra +
            '\n   Return = %s([\n%s\n   ])\nend\n' % (name,
                                                     '\n'.join(tests)))


def oz_path(path):
    return '[' + ' '.join(oz_atom(p) for p in path) + ']'


def base_record(modules):
    pairs = ' '.join('%s:%s' % (oz_atom(m), m) for m in sorted(modules))
    return '   Base = base(%s)\n' % pairs


class Generator:
    def __init__(self):
        self.entries, self.props, self.examples = extract()
        self.gaps = read_gaps()
        self.notes = read_example_notes()
        self.errors = []
        self.stats = {}

    def count(self, what):
        self.stats[what] = self.stats.get(what, 0) + 1

    # -- api_surface.oz and api_tk.oz --------------------------------------

    def api_tests(self, modules_filter):
        tests = []
        base_modules = set()
        entries = [e for e in self.entries if modules_filter(e.module)]
        modules = sorted({e.module for e in entries} |
                         {m for m in self.unsupported_modules()
                          if modules_filter(m)})
        module_gap = {}
        for m in modules:
            g = find_gap(self.gaps, m)
            if g and g.status in ('unsupported', 'unsupported-pending'):
                module_gap[m] = g
                tests.append(test_record(
                    'module ' + m,
                    '            {CheckUnsupported %s}' % oz_atom(m),
                    ['api', 'unsupported'],
                    xfail=g.reason or 'not explicitly unsupported yet'
                    if g.status == 'unsupported-pending' else None))
                self.count('module unsupported')
        for e in sorted(entries, key=lambda e: (e.module, e.name)):
            if e.module in module_gap:
                continue
            if e.base:
                base_modules.add(e.module)
            g = find_gap(self.gaps, e.name)
            xfail = None
            arities = sorted(e.arities)
            if g:
                if g.status == 'skip':
                    self.count('entry skipped')
                    continue
                if g.status == 'erratum':
                    if 'arity' in g.args:
                        arities = [int(a) for a in g.args['arity'].split(',')]
                if g.status == 'missing':
                    xfail = g.reason or 'missing'
            base = 'Base'
            m = oz_atom(e.module)
            if g and g.status in ('unsupported', 'unsupported-pending'):
                body = '            {CheckAbsent %s %s %s}' % (
                    base, m, oz_path(e.path))
                if g.status == 'unsupported-pending':
                    xfail = g.reason or 'not explicitly unsupported yet'
            elif e.kind == 'proc':
                body = '            {CheckProc %s %s %s [%s]}' % (
                    base, m, oz_path(e.path),
                    ' '.join(str(a) for a in arities))
            elif e.kind == 'value':
                body = '            {CheckValue %s %s %s}' % (
                    base, m, oz_path(e.path))
            else:
                if e.module == e.cls[0] and len(e.cls) == 1 and e.base:
                    # A class of the base environment, e.g. BaseObject
                    body = '            {CheckMethod base(%s:%s) %s nil %s}' % (
                        m, e.module, m, oz_atom(e.path[0]))
                else:
                    body = '            {CheckMethod %s %s %s %s}' % (
                        base, m, oz_path(e.cls), oz_atom(e.path[0]))
            tests.append(test_record(e.name, body + '  %% ' + e.where,
                                     ['api', e.module], xfail=xfail))
            self.count('entry xfail' if xfail else 'entry')
            if e.alias and e.alias != e.module and e.base:
                ag = find_gap(self.gaps, 'alias:' + e.alias)
                if ag and ag.status == 'skip':
                    continue
                tests.append(test_record(
                    'variable ' + e.alias,
                    '            {CheckVariable %s}' % oz_string(e.alias),
                    ['api', 'base'],
                    xfail=(ag.reason or 'missing') if ag and
                    ag.status == 'missing' else None))
                self.count('variable')
        return tests, base_modules

    def api_file(self, name, modules_filter):
        tests, base_modules = self.api_tests(modules_filter)
        return functor(name, ['Module', 'Compiler'], tests,
                       extra=base_record(base_modules))

    # -- properties.oz -------------------------------------------------------

    def properties_file(self):
        tests = []
        for key, where in self.props:
            g = find_gap(self.gaps, 'property:' + key)
            if g and g.status == 'skip':
                continue
            absent = g and g.status in ('unsupported', 'unsupported-pending')
            if absent:
                body = ('            if {Property.condGet %s Missing} \\= '
                        'Missing then {Fail \'property %s exists but is '
                        'listed as unsupported\'} end') % (oz_atom(key), key)
            else:
                body = ('            if {Property.condGet %s Missing} == '
                        'Missing then {Fail \'property %s is missing\'} '
                        'end') % (oz_atom(key), key)
            xfail = None
            if g and g.status in ('missing', 'unsupported-pending'):
                xfail = g.reason or g.status
            tests.append(test_record('property ' + key,
                                     body + '  %% ' + where,
                                     ['property'], xfail=xfail))
            self.count('property xfail' if xfail else 'property')
        helpers = ('   Missing = {NewName}\n'
                   '   proc {Fail Msg} raise api(Msg) end end\n')
        return functor('properties', ['Property'], tests, helpers=helpers)

    # -- examples.oz -------------------------------------------------------

    def unsupported_modules(self):
        return {g.item for g in self.gaps
                if g.status in ('unsupported', 'unsupported-pending')
                and re.match(r'^[A-Z]\w*$', g.item)}

    def examples_file(self):
        unsupported = self.unsupported_modules()
        tests = []
        seen = set()
        for ex in self.examples:
            note = self.notes.get(ex.where, {})
            if ex.where in self.notes:
                seen.add(ex.where)
            if 'skip' in note:
                self.count('example skipped (examples.txt)')
                continue
            if 'code' not in note and re.search(r'\?.\{|\.\.\.', ex.code):
                self.count('example schema (placeholders)')
                continue
            code = note.get('code', ex.code)
            expect = note.get('expect', ex.expect)
            if expect is None:
                self.count('example without result')
                continue
            used = set(re.findall(r'\b([A-Z][A-Za-z0-9]*)\.[a-z\']', code))
            if used & unsupported:
                self.count('example of unsupported module')
                continue
            body = ('            {CheckExample %s\n'
                    '             %s}') % (oz_string(code), oz_string(expect))
            tests.append(test_record('example ' + ex.where, body,
                                     ['example'], xfail=note.get('xfail')))
            self.count('example xfail' if 'xfail' in note else 'example')
        for k, v in self.notes.items():
            if k not in seen:
                self.errors.append('%s:%d: no example at %s' % (
                    EXAMPLES, v['line'], k))
        helpers = '''   proc {Fail Msg} raise api(Msg) end end
   %% Modules available to the examples besides the base environment
   Env = env('OS':OS 'Open':Open 'Pickle':Pickle 'Property':Property
             'Space':Space 'Combinator':Combinator 'RecordC':RecordC
             'Error':Error 'Resolve':Resolve 'URL':URL 'Module':Module
             'System':System 'Application':Application
             'Browse':proc {$ _} skip end 'Show':proc {$ _} skip end)
   %% Evaluate an expression with the compiler.  Variables that the
   %% expression leaves free are declared by the generator.  Exceptions are
   %% caught in the evaluated code, since they would otherwise escape the
   %% compiler's thread.
   fun {Eval VS}
      R = {Compiler.evalExpression
           'try ok('#VS#') catch ZzE then exc(ZzE) end' Env _}
   in
      case R of ok(V) then V
      [] exc(E) then raise E end
      end
   end
   proc {CheckExample Code Expect}
      V = {Eval Code}
      W = {Eval Expect}
   in
      if V \\= W then
         {Fail 'documented example gives '#{Value.toVirtualString V 5 10}#
          ', documented: '#{Value.toVirtualString W 5 10}}
      end
   end
'''
        return functor('examples', ['Compiler', 'OS', 'Open', 'Pickle',
                                    'Property', 'Space', 'Combinator',
                                    'RecordC', 'Error', 'Resolve', 'URL',
                                    'Module', 'System', 'Application'],
                       tests, helpers=helpers)

    def outputs(self):
        out = {
            'api_surface.oz': self.api_file(
                'api', lambda m: m not in TK_MODULES),
            'api_tk.oz': self.api_file('apiTk', lambda m: m in TK_MODULES),
            'properties.oz': self.properties_file(),
            'examples.oz': self.examples_file(),
        }
        for g in self.gaps:
            if not g.used and not re.match(r'^[A-Z]\w*$', g.item):
                self.errors.append('%s:%d: %s matches nothing in the '
                                   'documentation' % (GAPS, g.line, g.item))
        return out


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawTextHelpFormatter)
    ap.add_argument('--check', action='store_true',
                    help='fail if the generated files are not up to date')
    ap.add_argument('--list', action='store_true',
                    help='print the extracted entries, properties and '
                    'examples')
    args = ap.parse_args()
    gen = Generator()
    if args.list:
        for e in sorted(gen.entries, key=lambda e: e.name):
            print('%-8s %-40s %-8s %s' % (e.kind, e.name,
                                          ','.join(map(str, sorted(e.arities))),
                                          e.where))
        for k, w in gen.props:
            print('property %-40s %s' % (k, w))
        for ex in gen.examples:
            print('example  %-40s %s' % (ex.where,
                                         'yields' if ex.expect else ''))
        return 0
    out = gen.outputs()
    for err in gen.errors:
        print('error: ' + err, file=sys.stderr)
    if gen.errors:
        return 1
    stale = []
    for name, content in out.items():
        path = os.path.join(HERE, name)
        old = open(path, encoding='utf-8').read() if os.path.exists(path) \
            else None
        if old != content:
            stale.append(name)
            if not args.check:
                with open(path, 'w', encoding='utf-8') as f:
                    f.write(content)
    if args.check:
        if stale:
            print('Out of date, run platform-test/doc/generate.py: ' +
                  ' '.join(stale), file=sys.stderr)
            return 1
        return 0
    for k in sorted(gen.stats):
        print('%5d %s' % (gen.stats[k], k))
    if stale:
        print('Wrote ' + ' '.join(stale))
    return 0


if __name__ == '__main__':
    sys.exit(main())
