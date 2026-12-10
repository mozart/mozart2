#!/usr/bin/env python3
"""Generate platform tests from the Mozart 1.4 documentation.

Reads the SGML sources in doc/mozart-1.4 and writes, in this directory:

  api_surface.oz   every documented procedure, value, class method and base
                   environment variable exists, with the documented arity
  api_tk.oz        the same for Tk and TkTools (needs a display, not run by
                   ctest)
  properties.oz    every documented property exists
  examples.oz      documented examples give the documented results
  tutorials.oz     code of the Open Programming and Application
                   Programming tutorials runs and gives the documented
                   results

Known differences between Mozart2 and the documentation are listed in
known-gaps.txt; annotations of the examples are in examples.txt, those of
the tutorials in tutorials.txt.  See README.md.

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
TUTORIALS = os.path.join(HERE, 'tutorials.txt')

# Documentation chapters that describe the base environment; the modules of
# the other chapters (system/) are loaded from x-oz://system/<Module>.ozf.
BASE_DIR = 'base'
SYSTEM_DIR = 'system'
# Tutorials: Open Programming and Application Programming.
TUTORIAL_DIRS = ('op', 'apptut')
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
        if '.' not in key and group and group != 'Property':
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
# Tutorial code
# --------------------------------------------------------------------------

class Snippet:
    """A piece of code of a tutorial.

    kind: 'chunk' (a named <chunk> of a literate program; the parts of a
    chunk defined several times are concatenated), 'block' (a <<<...>>>),
    'display' (a <code display>) or 'extern' (a file shown with
    <code.extern>).  key: 'dir/file.sgml:Title' for a chunk,
    'dir/file.sgml:LINE' for a block or display, 'dir/file' for an extern.
    """

    def __init__(self, key, kind, d, name, code, auto_skip=None):
        self.key, self.kind, self.dir, self.name = key, kind, d, name
        self.code = code
        self.auto_skip = auto_skip    # reason for a snippet that is not Oz

    def refs(self):
        return CHUNK_REF.findall(self.code)


CHUNK_REF = re.compile(r'<chunk\.ref/([^/]*)/')
SHELL_COMMAND = re.compile(r'^\s*(ozc|ozl|ozengine|ozd|ozplatform|lmf\.exe)\b')
PLACEHOLDER = re.compile(r'\?.?\{|\.\.\.')


def unescape_code(s):
    s = s.replace('&ellipsis;', '...').replace('&nbsp;', ' ')
    return html.unescape(s)


def parse_tutorial(d, fn, txt, snippets, by_name):
    rel = d + '/' + fn

    def add(key, kind, name, code, auto_skip=None):
        s = Snippet(key, kind, d, name, code, auto_skip)
        snippets.append(s)
        by_name[(d, name)] = s
        return s

    # Literate programs: <chunk><title/Name/ code </chunk>.  The EXAMPLES
    # chunks of the Open Programming chapters assemble the chapter's chunks
    # into the demo file of the OPI (with declare); they are not
    # documentation.
    for m in re.finditer(r'(?is)<chunk\b[^>]*>\s*<title/([^/]*)/\n?(.*?)'
                         r'</chunk>', txt):
        name = m.group(1).strip()
        if name == 'EXAMPLES':
            continue
        code = unescape_code(m.group(2))
        if (d, name) in by_name:
            by_name[(d, name)].code += code
            continue
        add('%s:%s' % (rel, name), 'chunk', name, code,
            'C++ code of a native functor' if name.endswith('.cc') else None)
    # Inline blocks <<<...>>> (two of them end with >> only).
    for m in re.finditer(r'<<<(.*?)>>>?', txt, re.S):
        code = unescape_code(m.group(1)).strip('\n')
        line = lineno(txt, m.start())
        name = '%s:%d' % (fn, line)
        add(rel + ':%d' % line, 'block', name, code,
            'shell command' if SHELL_COMMAND.match(code) else None)
    # <code display>...</code> and <code display/.../
    for m in re.finditer(r'(?is)<code\s+display\b([^>/]*)(?:>(.*?)</code>|'
                         r'/([^/]*)/)', txt):
        attrs = m.group(1)
        code = unescape_code(m.group(2) if m.group(2) is not None
                             else m.group(3)).strip('\n')
        line = lineno(txt, m.start())
        lang = re.search(r'proglang=(\w+)', attrs)
        skip = None
        if lang and lang.group(1) == 'sh':
            skip = 'shell command'
        elif lang and lang.group(1) != 'oz':
            skip = 'output of a program, not code'
        add(rel + ':%d' % line, 'display', '%s:%d' % (fn, line), code, skip)
    # Files shown with <code.extern display to="file">
    for m in re.finditer(r'(?i)<code\.extern\b([^>]*)\bto="([^"]*)"([^>]*)>',
                         txt):
        name = m.group(2)
        lang = re.search(r'proglang=(\w+)', m.group(1) + m.group(3))
        with open(os.path.join(DOCDIR, d, name), encoding='latin-1') as f:
            code = f.read()
        add(d + '/' + name, 'extern', name, code,
            '%s code, not Oz' % lang.group(1) if lang else None)


def extract_tutorials():
    snippets, by_name = [], {}
    for d in TUTORIAL_DIRS:
        for fn in sorted(os.listdir(os.path.join(DOCDIR, d))):
            if not fn.endswith('.sgml'):
                continue
            with open(os.path.join(DOCDIR, d, fn), encoding='latin-1') as f:
                parse_tutorial(d, fn, f.read(), snippets, by_name)
    return snippets, by_name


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

def read_example_notes(path=EXAMPLES, fields=('skip', 'xfail', 'code',
                                              'expect')):
    """Blocks of the form

        [base/records.sgml:129]
        skip: reason
        xfail: reason
        code: Oz expression           (may continue on indented lines)
        expect: Oz expression
    """
    notes, cur = {}, None
    key = None
    with open(path, encoding='utf-8') as f:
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
            m = re.match(r'(\w+):\s?(.*)$', line)
            if m and m.group(1) in fields and cur is not None:
                key = m.group(1)
                cur[key] = m.group(2)
                continue
            if key in ('code', 'expect') and line.startswith((' ', '\t')):
                cur[key] += '\n' + line.strip()
                continue
            sys.exit('%s:%d: cannot parse: %s' % (path, n, line))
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
%%% Do not edit: edit known-gaps.txt, examples.txt or tutorials.txt and run
%%% the generator.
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


TUTORIAL_HELPERS = '''   proc {Fail Msg} raise tutorial(Msg) end end
   IsWindows = {Property.get 'platform.os'} == win32
   %% Run P in a new temporary directory, the current directory.  The
   %% braces of the names of OS.tmpnam are not valid in a url.
   proc {InTmpDir P}
      Old = {OS.getCWD}
      Dir = {Filter {VirtualString.toString {OS.tmpnam}}
             fun {$ C} C \\= &{ andthen C \\= &} end}
   in
      if {OS.system 'mkdir "'#Dir#'"'} \\= 0 then
         {Fail 'cannot create '#Dir}
      end
      {OS.chDir Dir}
      try {P}
      finally
         {OS.chDir Old}
         _ = {OS.system if IsWindows then 'rmdir /s /q' else 'rm -rf' end#
                         ' "'#Dir#'"'}
      end
   end
   %% Apply the functor F with a new module manager, in which the modules
   %% Mods (a list of Url#Module) stand for the ones at these urls
   fun {ApplyWith F Mods}
      M = {New Module.manager init}
   in
      for U#X in Mods do {M enter(url:U X)} end
      {M apply(F $)}
   end
   %% An Application module for a functor run as an application: its
   %% arguments are Args, Status is the status it exits with
   fun {FakeApplication Args Status}
      application(getArgs:fun {$ _} Args end
                  getCmdArgs:fun {$ _} Args end
                  getCgiArgs:fun {$ _} Args end
                  exit:proc {$ S} Status = S end)
   end
   %% Run the code of a tutorial (a statement, whose variables are
   %% declared), in a temporary directory, with the compiler.  The values
   %% given to Browse (or Show) must match the pattern Expect.  The code
   %% can call {WaitBrowsed N} to wait until N values are browsed, and
   %% {Browsed} returns the list of the values browsed so far.
   proc {RunTutorial Code Expect}
      Stream
      BrowsePort = {NewPort Stream}
      proc {Browse X} {Port.send BrowsePort X} end
      fun {Prefix Xs}
         if {IsDet Xs} then
            case Xs of X|Xr then X|{Prefix Xr} else nil end
         else nil end
      end
      fun {Browsed} {Prefix Stream} end
      proc {WaitBrowsed N} _ = {List.drop Stream N} end
      Env = env('Browse':Browse 'Show':Browse 'Browsed':Browsed
                'WaitBrowsed':WaitBrowsed
                'ApplyWith':ApplyWith 'FakeApplication':FakeApplication
                'Compiler':Compiler 'OS':OS 'Open':Open 'Pickle':Pickle
                'Property':Property 'Module':Module 'System':System
                'Application':Application 'Error':Error
                'Resolve':Resolve 'URL':URL)
      R
   in
      {InTmpDir
       proc {$}
          R = {Compiler.evalExpression
               'try local\\n'#Code#'\\nin\\n'#
               'case {Browsed} of '#Expect#' then ok else bad({Browsed}) end'#
               '\\nend catch ZzE then exc(ZzE) end' Env _}
       end}
      case R of ok then skip
      [] bad(L) then
         {Fail 'browsed '#{Value.toVirtualString L 6 20}#
          ', expected '#Expect}
      [] exc(E) then raise E end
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
        self.snippets, self.by_name = extract_tutorials()
        self.tutorial_notes = read_example_notes(
            TUTORIALS, ('skip', 'xfail', 'code', 'expect', 'timeout',
                        'covers', 'posix'))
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

    # -- tutorials.oz --------------------------------------------------------

    def tutorial_note(self, s):
        if s.key in self.tutorial_notes:
            self.tutorial_notes[s.key]['used'] = True
            return self.tutorial_notes[s.key]
        for k, v in self.tutorial_notes.items():
            if any(c in k for c in '*?[') and fnmatch.fnmatchcase(s.key, k):
                v['used'] = True
                return v
        return {}

    def expand(self, s, code, used, stack=()):
        """Replace the <chunk.ref/Name/ of code (in the tutorial of s) by
        the code of the snippets they name, recursively."""
        def ref(m):
            t = self.by_name.get((s.dir, m.group(1).strip()))
            if t is None:
                self.errors.append('%s: no snippet named %s' % (
                    s.key, m.group(1)))
                return ''
            if t.key in stack:
                self.errors.append('%s: recursive reference' % t.key)
                return ''
            used.add(t.key)
            # A declare only makes sense in the OPI.
            body = re.sub(r'^\s*declare\b', '', t.code)
            return self.expand(t, body, used, stack + (t.key,))
        return CHUNK_REF.sub(ref, code)

    def tutorials_file(self):
        tests = []
        status = {}          # snippet key -> run | xfail | skip | None
        for s in self.snippets:
            note = self.tutorial_note(s)
            self.count('tutorial snippet found')
            if 'skip' in note:
                used = set()
                self.expand(s, s.code, used)
                status.setdefault(s.key, 'skip')
                for k in used:
                    status.setdefault(k, 'skip')
                continue
            if 'code' not in note and 'expect' not in note:
                if s.auto_skip:
                    status[s.key] = 'auto: ' + s.auto_skip
                elif PLACEHOLDER.search(s.code):
                    status[s.key] = 'auto: schema with placeholders'
                else:
                    status.setdefault(s.key, None)
                continue
            used = {s.key}
            code = self.expand(s, note.get('code', s.code), used)
            for k in note.get('covers', '').split(','):
                k = k.strip()
                if not k:
                    continue
                if not any(t.key == k for t in self.snippets):
                    self.errors.append('%s: covers: no snippet %s' % (
                        s.key, k))
                used.add(k)
            outcome = 'xfail' if 'xfail' in note else 'run'
            for k in used:
                if status.get(k) in (None, 'skip') or outcome == 'run':
                    status[k] = outcome
            body = ('            {RunTutorial %s\n             %s}' % (
                oz_string(code.strip('\n')),
                oz_string(note.get('expect', '_'))))
            if 'posix' in note:
                body = ('            if {Not IsWindows} then\n%s\n'
                        '            end' % body)
            tests.append(test_record(
                'tutorial ' + s.key, body, ['tutorial', s.dir],
                xfail=note.get('xfail'),
                timeout=int(note['timeout']) if 'timeout' in note else None))
            self.count('tutorial test xfail' if 'xfail' in note
                       else 'tutorial test')
        for s in self.snippets:
            st = status.get(s.key)
            if st is None:
                self.errors.append('%s: the snippet %s is neither tested nor '
                                   'skipped' % (TUTORIALS, s.key))
            elif st.startswith('auto: '):
                self.count('tutorial snippet skipped (%s)' % st[6:])
            else:
                self.count('tutorial snippet ' + {'run': 'run',
                                                  'xfail': 'xfailed',
                                                  'skip': 'skipped'}[st])
        for k, v in self.tutorial_notes.items():
            if not v.get('used'):
                self.errors.append('%s:%d: no snippet %s' % (
                    TUTORIALS, v['line'], k))
        helpers = TUTORIAL_HELPERS
        return functor('tutorials', ['Compiler', 'OS', 'Open', 'Pickle',
                                     'Property', 'Module', 'System',
                                     'Application', 'Error', 'Resolve',
                                     'URL'],
                       tests, helpers=helpers)

    def outputs(self):
        out = {
            'api_surface.oz': self.api_file(
                'api', lambda m: m not in TK_MODULES),
            'api_tk.oz': self.api_file('apiTk', lambda m: m in TK_MODULES),
            'properties.oz': self.properties_file(),
            'examples.oz': self.examples_file(),
            'tutorials.oz': self.tutorials_file(),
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
        for sn in gen.snippets:
            print('snippet  %-7s %-60s %s' % (sn.kind, sn.key,
                                             sn.auto_skip or ''))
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
