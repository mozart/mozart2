
namespace biref {
using namespace ::mozart;

class ModArray: public BuiltinModule {
public:
  ModArray(VM vm): BuiltinModule(vm, "Array") {
    instanceNew.setModuleName("Array");
    instanceIs.setModuleName("Array");
    instanceLow.setModuleName("Array");
    instanceHigh.setModuleName("Array");
    instanceGet.setModuleName("Array");
    instancePut.setModuleName("Array");
    instanceExchangeFun.setModuleName("Array");

    UnstableField fields[] = {
      {build(vm, "new"), build(vm, instanceNew)},
      {build(vm, "is"), build(vm, instanceIs)},
      {build(vm, "low"), build(vm, instanceLow)},
      {build(vm, "high"), build(vm, instanceHigh)},
      {build(vm, "get"), build(vm, instanceGet)},
      {build(vm, "put"), build(vm, instancePut)},
      {build(vm, "exchangeFun"), build(vm, instanceExchangeFun)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModArray::New instanceNew;
  mozart::builtins::ModArray::Is instanceIs;
  mozart::builtins::ModArray::Low instanceLow;
  mozart::builtins::ModArray::High instanceHigh;
  mozart::builtins::ModArray::Get instanceGet;
  mozart::builtins::ModArray::Put instancePut;
  mozart::builtins::ModArray::ExchangeFun instanceExchangeFun;
};
void registerBuiltinModArray(VM vm) {
  auto module = std::make_shared<ModArray>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModAtom: public BuiltinModule {
public:
  ModAtom(VM vm): BuiltinModule(vm, "Atom") {
    instanceIs.setModuleName("Atom");

    UnstableField fields[] = {
      {build(vm, "is"), build(vm, instanceIs)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModAtom::Is instanceIs;
};
void registerBuiltinModAtom(VM vm) {
  auto module = std::make_shared<ModAtom>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModVirtualString: public BuiltinModule {
public:
  ModVirtualString(VM vm): BuiltinModule(vm, "VirtualString") {
    instanceIs.setModuleName("VirtualString");
    instanceToCompactString.setModuleName("VirtualString");
    instanceToCharList.setModuleName("VirtualString");
    instanceToAtom.setModuleName("VirtualString");
    instanceLength.setModuleName("VirtualString");
    instanceToFloat.setModuleName("VirtualString");

    UnstableField fields[] = {
      {build(vm, "is"), build(vm, instanceIs)},
      {build(vm, "toCompactString"), build(vm, instanceToCompactString)},
      {build(vm, "toCharList"), build(vm, instanceToCharList)},
      {build(vm, "toAtom"), build(vm, instanceToAtom)},
      {build(vm, "length"), build(vm, instanceLength)},
      {build(vm, "toFloat"), build(vm, instanceToFloat)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModVirtualString::Is instanceIs;
  mozart::builtins::ModVirtualString::ToCompactString instanceToCompactString;
  mozart::builtins::ModVirtualString::ToCharList instanceToCharList;
  mozart::builtins::ModVirtualString::ToAtom instanceToAtom;
  mozart::builtins::ModVirtualString::Length instanceLength;
  mozart::builtins::ModVirtualString::ToFloat instanceToFloat;
};
void registerBuiltinModVirtualString(VM vm) {
  auto module = std::make_shared<ModVirtualString>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModBoot: public BuiltinModule {
public:
  ModBoot(VM vm): BuiltinModule(vm, "Boot") {
    instanceGetInternal.setModuleName("Boot");
    instanceGetNative.setModuleName("Boot");

    UnstableField fields[] = {
      {build(vm, "getInternal"), build(vm, instanceGetInternal)},
      {build(vm, "getNative"), build(vm, instanceGetNative)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModBoot::GetInternal instanceGetInternal;
  mozart::builtins::ModBoot::GetNative instanceGetNative;
};
void registerBuiltinModBoot(VM vm) {
  auto module = std::make_shared<ModBoot>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModBrowser: public BuiltinModule {
public:
  ModBrowser(VM vm): BuiltinModule(vm, "Browser") {
    instanceIsRecordCVar.setModuleName("Browser");
    instanceChunkWidth.setModuleName("Browser");
    instanceChunkArity.setModuleName("Browser");
    instanceShortName.setModuleName("Browser");
    instanceGetsBoundB.setModuleName("Browser");
    instanceVarSpace.setModuleName("Browser");
    instanceProcLoc.setModuleName("Browser");
    instanceAddr.setModuleName("Browser");

    UnstableField fields[] = {
      {build(vm, "isRecordCVar"), build(vm, instanceIsRecordCVar)},
      {build(vm, "chunkWidth"), build(vm, instanceChunkWidth)},
      {build(vm, "chunkArity"), build(vm, instanceChunkArity)},
      {build(vm, "shortName"), build(vm, instanceShortName)},
      {build(vm, "getsBoundB"), build(vm, instanceGetsBoundB)},
      {build(vm, "varSpace"), build(vm, instanceVarSpace)},
      {build(vm, "procLoc"), build(vm, instanceProcLoc)},
      {build(vm, "addr"), build(vm, instanceAddr)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModBrowser::IsRecordCVar instanceIsRecordCVar;
  mozart::builtins::ModBrowser::ChunkWidth instanceChunkWidth;
  mozart::builtins::ModBrowser::ChunkArity instanceChunkArity;
  mozart::builtins::ModBrowser::ShortName instanceShortName;
  mozart::builtins::ModBrowser::GetsBoundB instanceGetsBoundB;
  mozart::builtins::ModBrowser::VarSpace instanceVarSpace;
  mozart::builtins::ModBrowser::ProcLoc instanceProcLoc;
  mozart::builtins::ModBrowser::Addr instanceAddr;
};
void registerBuiltinModBrowser(VM vm) {
  auto module = std::make_shared<ModBrowser>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModCell: public BuiltinModule {
public:
  ModCell(VM vm): BuiltinModule(vm, "Cell") {
    instanceNew.setModuleName("Cell");
    instanceIs.setModuleName("Cell");
    instanceExchangeFun.setModuleName("Cell");
    instanceAccess.setModuleName("Cell");
    instanceAssign.setModuleName("Cell");

    UnstableField fields[] = {
      {build(vm, "new"), build(vm, instanceNew)},
      {build(vm, "is"), build(vm, instanceIs)},
      {build(vm, "exchangeFun"), build(vm, instanceExchangeFun)},
      {build(vm, "access"), build(vm, instanceAccess)},
      {build(vm, "assign"), build(vm, instanceAssign)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModCell::New instanceNew;
  mozart::builtins::ModCell::Is instanceIs;
  mozart::builtins::ModCell::ExchangeFun instanceExchangeFun;
  mozart::builtins::ModCell::Access instanceAccess;
  mozart::builtins::ModCell::Assign instanceAssign;
};
void registerBuiltinModCell(VM vm) {
  auto module = std::make_shared<ModCell>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModChunk: public BuiltinModule {
public:
  ModChunk(VM vm): BuiltinModule(vm, "Chunk") {
    instanceNew.setModuleName("Chunk");
    instanceIs.setModuleName("Chunk");

    UnstableField fields[] = {
      {build(vm, "new"), build(vm, instanceNew)},
      {build(vm, "is"), build(vm, instanceIs)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModChunk::New instanceNew;
  mozart::builtins::ModChunk::Is instanceIs;
};
void registerBuiltinModChunk(VM vm) {
  auto module = std::make_shared<ModChunk>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModCoders: public BuiltinModule {
public:
  ModCoders(VM vm): BuiltinModule(vm, "Coders") {
    instanceEncode.setModuleName("Coders");
    instanceDecode.setModuleName("Coders");

    UnstableField fields[] = {
      {build(vm, "encode"), build(vm, instanceEncode)},
      {build(vm, "decode"), build(vm, instanceDecode)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModCoders::Encode instanceEncode;
  mozart::builtins::ModCoders::Decode instanceDecode;
};
void registerBuiltinModCoders(VM vm) {
  auto module = std::make_shared<ModCoders>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModCompactString: public BuiltinModule {
public:
  ModCompactString(VM vm): BuiltinModule(vm, "CompactString") {
    instanceIsCompactString.setModuleName("CompactString");
    instanceIsCompactByteString.setModuleName("CompactString");
    instanceCharAt.setModuleName("CompactString");
    instanceAppend.setModuleName("CompactString");
    instanceSlice.setModuleName("CompactString");
    instanceSearch.setModuleName("CompactString");
    instanceHasPrefix.setModuleName("CompactString");
    instanceHasSuffix.setModuleName("CompactString");

    UnstableField fields[] = {
      {build(vm, "isCompactString"), build(vm, instanceIsCompactString)},
      {build(vm, "isCompactByteString"), build(vm, instanceIsCompactByteString)},
      {build(vm, "charAt"), build(vm, instanceCharAt)},
      {build(vm, "append"), build(vm, instanceAppend)},
      {build(vm, "slice"), build(vm, instanceSlice)},
      {build(vm, "search"), build(vm, instanceSearch)},
      {build(vm, "hasPrefix"), build(vm, instanceHasPrefix)},
      {build(vm, "hasSuffix"), build(vm, instanceHasSuffix)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModCompactString::IsCompactString instanceIsCompactString;
  mozart::builtins::ModCompactString::IsCompactByteString instanceIsCompactByteString;
  mozart::builtins::ModCompactString::CharAt instanceCharAt;
  mozart::builtins::ModCompactString::Append instanceAppend;
  mozart::builtins::ModCompactString::Slice instanceSlice;
  mozart::builtins::ModCompactString::Search instanceSearch;
  mozart::builtins::ModCompactString::HasPrefix instanceHasPrefix;
  mozart::builtins::ModCompactString::HasSuffix instanceHasSuffix;
};
void registerBuiltinModCompactString(VM vm) {
  auto module = std::make_shared<ModCompactString>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModCompilerSupport: public BuiltinModule {
public:
  ModCompilerSupport(VM vm): BuiltinModule(vm, "CompilerSupport") {
    instanceFeatureLess.setModuleName("CompilerSupport");
    instanceNewCodeArea.setModuleName("CompilerSupport");
    instanceNewAbstraction.setModuleName("CompilerSupport");
    instanceSetUUID.setModuleName("CompilerSupport");
    instanceIsArity.setModuleName("CompilerSupport");
    instanceMakeArityDynamic.setModuleName("CompilerSupport");
    instanceMakeRecordFromArity.setModuleName("CompilerSupport");
    instanceNewPatMatWildcard.setModuleName("CompilerSupport");
    instanceNewPatMatCapture.setModuleName("CompilerSupport");
    instanceNewPatMatConjunction.setModuleName("CompilerSupport");
    instanceNewPatMatOpenRecord.setModuleName("CompilerSupport");
    instanceIsBuiltin.setModuleName("CompilerSupport");
    instanceGetBuiltinInfo.setModuleName("CompilerSupport");
    instanceIsUniqueName.setModuleName("CompilerSupport");

    UnstableField fields[] = {
      {build(vm, "featureLess"), build(vm, instanceFeatureLess)},
      {build(vm, "newCodeArea"), build(vm, instanceNewCodeArea)},
      {build(vm, "newAbstraction"), build(vm, instanceNewAbstraction)},
      {build(vm, "setUUID"), build(vm, instanceSetUUID)},
      {build(vm, "isArity"), build(vm, instanceIsArity)},
      {build(vm, "makeArityDynamic"), build(vm, instanceMakeArityDynamic)},
      {build(vm, "makeRecordFromArity"), build(vm, instanceMakeRecordFromArity)},
      {build(vm, "newPatMatWildcard"), build(vm, instanceNewPatMatWildcard)},
      {build(vm, "newPatMatCapture"), build(vm, instanceNewPatMatCapture)},
      {build(vm, "newPatMatConjunction"), build(vm, instanceNewPatMatConjunction)},
      {build(vm, "newPatMatOpenRecord"), build(vm, instanceNewPatMatOpenRecord)},
      {build(vm, "isBuiltin"), build(vm, instanceIsBuiltin)},
      {build(vm, "getBuiltinInfo"), build(vm, instanceGetBuiltinInfo)},
      {build(vm, "isUniqueName"), build(vm, instanceIsUniqueName)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModCompilerSupport::FeatureLess instanceFeatureLess;
  mozart::builtins::ModCompilerSupport::NewCodeArea instanceNewCodeArea;
  mozart::builtins::ModCompilerSupport::NewAbstraction instanceNewAbstraction;
  mozart::builtins::ModCompilerSupport::SetUUID instanceSetUUID;
  mozart::builtins::ModCompilerSupport::IsArity instanceIsArity;
  mozart::builtins::ModCompilerSupport::MakeArityDynamic instanceMakeArityDynamic;
  mozart::builtins::ModCompilerSupport::MakeRecordFromArity instanceMakeRecordFromArity;
  mozart::builtins::ModCompilerSupport::NewPatMatWildcard instanceNewPatMatWildcard;
  mozart::builtins::ModCompilerSupport::NewPatMatCapture instanceNewPatMatCapture;
  mozart::builtins::ModCompilerSupport::NewPatMatConjunction instanceNewPatMatConjunction;
  mozart::builtins::ModCompilerSupport::NewPatMatOpenRecord instanceNewPatMatOpenRecord;
  mozart::builtins::ModCompilerSupport::IsBuiltin instanceIsBuiltin;
  mozart::builtins::ModCompilerSupport::GetBuiltinInfo instanceGetBuiltinInfo;
  mozart::builtins::ModCompilerSupport::IsUniqueName instanceIsUniqueName;
};
void registerBuiltinModCompilerSupport(VM vm) {
  auto module = std::make_shared<ModCompilerSupport>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModDebug: public BuiltinModule {
public:
  ModDebug(VM vm): BuiltinModule(vm, "Debug") {
    instanceGetRaiseOnBlock.setModuleName("Debug");
    instanceSetRaiseOnBlock.setModuleName("Debug");
    instanceSetId.setModuleName("Debug");
    instanceBreakpoint.setModuleName("Debug");

    UnstableField fields[] = {
      {build(vm, "getRaiseOnBlock"), build(vm, instanceGetRaiseOnBlock)},
      {build(vm, "setRaiseOnBlock"), build(vm, instanceSetRaiseOnBlock)},
      {build(vm, "setId"), build(vm, instanceSetId)},
      {build(vm, "breakpoint"), build(vm, instanceBreakpoint)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModDebug::GetRaiseOnBlock instanceGetRaiseOnBlock;
  mozart::builtins::ModDebug::SetRaiseOnBlock instanceSetRaiseOnBlock;
  mozart::builtins::ModDebug::SetId instanceSetId;
  mozart::builtins::ModDebug::Breakpoint instanceBreakpoint;
};
void registerBuiltinModDebug(VM vm) {
  auto module = std::make_shared<ModDebug>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModDictionary: public BuiltinModule {
public:
  ModDictionary(VM vm): BuiltinModule(vm, "Dictionary") {
    instanceNew.setModuleName("Dictionary");
    instanceIs.setModuleName("Dictionary");
    instanceIsEmpty.setModuleName("Dictionary");
    instanceMember.setModuleName("Dictionary");
    instanceGet.setModuleName("Dictionary");
    instanceCondGet.setModuleName("Dictionary");
    instancePut.setModuleName("Dictionary");
    instanceExchangeFun.setModuleName("Dictionary");
    instanceCondExchangeFun.setModuleName("Dictionary");
    instanceRemove.setModuleName("Dictionary");
    instanceRemoveAll.setModuleName("Dictionary");
    instanceKeys.setModuleName("Dictionary");
    instanceEntries.setModuleName("Dictionary");
    instanceItems.setModuleName("Dictionary");
    instanceClone.setModuleName("Dictionary");

    UnstableField fields[] = {
      {build(vm, "new"), build(vm, instanceNew)},
      {build(vm, "is"), build(vm, instanceIs)},
      {build(vm, "isEmpty"), build(vm, instanceIsEmpty)},
      {build(vm, "member"), build(vm, instanceMember)},
      {build(vm, "get"), build(vm, instanceGet)},
      {build(vm, "condGet"), build(vm, instanceCondGet)},
      {build(vm, "put"), build(vm, instancePut)},
      {build(vm, "exchangeFun"), build(vm, instanceExchangeFun)},
      {build(vm, "condExchangeFun"), build(vm, instanceCondExchangeFun)},
      {build(vm, "remove"), build(vm, instanceRemove)},
      {build(vm, "removeAll"), build(vm, instanceRemoveAll)},
      {build(vm, "keys"), build(vm, instanceKeys)},
      {build(vm, "entries"), build(vm, instanceEntries)},
      {build(vm, "items"), build(vm, instanceItems)},
      {build(vm, "clone"), build(vm, instanceClone)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModDictionary::New instanceNew;
  mozart::builtins::ModDictionary::Is instanceIs;
  mozart::builtins::ModDictionary::IsEmpty instanceIsEmpty;
  mozart::builtins::ModDictionary::Member instanceMember;
  mozart::builtins::ModDictionary::Get instanceGet;
  mozart::builtins::ModDictionary::CondGet instanceCondGet;
  mozart::builtins::ModDictionary::Put instancePut;
  mozart::builtins::ModDictionary::ExchangeFun instanceExchangeFun;
  mozart::builtins::ModDictionary::CondExchangeFun instanceCondExchangeFun;
  mozart::builtins::ModDictionary::Remove instanceRemove;
  mozart::builtins::ModDictionary::RemoveAll instanceRemoveAll;
  mozart::builtins::ModDictionary::Keys instanceKeys;
  mozart::builtins::ModDictionary::Entries instanceEntries;
  mozart::builtins::ModDictionary::Items instanceItems;
  mozart::builtins::ModDictionary::Clone instanceClone;
};
void registerBuiltinModDictionary(VM vm) {
  auto module = std::make_shared<ModDictionary>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModException: public BuiltinModule {
public:
  ModException(VM vm): BuiltinModule(vm, "Exception") {
    instanceRaise.setModuleName("Exception");
    instanceRaiseError.setModuleName("Exception");
    instanceFail.setModuleName("Exception");

    UnstableField fields[] = {
      {build(vm, "raise"), build(vm, instanceRaise)},
      {build(vm, "raiseError"), build(vm, instanceRaiseError)},
      {build(vm, "fail"), build(vm, instanceFail)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModException::Raise instanceRaise;
  mozart::builtins::ModException::RaiseError instanceRaiseError;
  mozart::builtins::ModException::Fail instanceFail;
};
void registerBuiltinModException(VM vm) {
  auto module = std::make_shared<ModException>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModInt: public BuiltinModule {
public:
  ModInt(VM vm): BuiltinModule(vm, "Int") {
    instanceIs.setModuleName("Int");
    instanceDiv.setModuleName("Int");
    instanceMod.setModuleName("Int");
    instancePlus1.setModuleName("Int");
    instanceMinus1.setModuleName("Int");

    UnstableField fields[] = {
      {build(vm, "is"), build(vm, instanceIs)},
      {build(vm, "div"), build(vm, instanceDiv)},
      {build(vm, "mod"), build(vm, instanceMod)},
      {build(vm, "+1"), build(vm, instancePlus1)},
      {build(vm, "-1"), build(vm, instanceMinus1)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModInt::Is instanceIs;
  mozart::builtins::ModInt::Div instanceDiv;
  mozart::builtins::ModInt::Mod instanceMod;
  mozart::builtins::ModInt::Plus1 instancePlus1;
  mozart::builtins::ModInt::Minus1 instanceMinus1;
};
void registerBuiltinModInt(VM vm) {
  auto module = std::make_shared<ModInt>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModFloat: public BuiltinModule {
public:
  ModFloat(VM vm): BuiltinModule(vm, "Float") {
    instanceIs.setModuleName("Float");
    instanceDivide.setModuleName("Float");
    instancePow.setModuleName("Float");
    instanceToInt.setModuleName("Float");
    instanceAcos.setModuleName("Float");
    instanceAcosh.setModuleName("Float");
    instanceAsin.setModuleName("Float");
    instanceAsinh.setModuleName("Float");
    instanceAtan.setModuleName("Float");
    instanceAtanh.setModuleName("Float");
    instanceAtan2.setModuleName("Float");
    instanceCeil.setModuleName("Float");
    instanceCos.setModuleName("Float");
    instanceCosh.setModuleName("Float");
    instanceExp.setModuleName("Float");
    instanceFloor.setModuleName("Float");
    instanceLog.setModuleName("Float");
    instanceFMod.setModuleName("Float");
    instanceRound.setModuleName("Float");
    instanceSin.setModuleName("Float");
    instanceSinh.setModuleName("Float");
    instanceSqrt.setModuleName("Float");
    instanceTan.setModuleName("Float");
    instanceTanh.setModuleName("Float");

    UnstableField fields[] = {
      {build(vm, "is"), build(vm, instanceIs)},
      {build(vm, "/"), build(vm, instanceDivide)},
      {build(vm, "pow"), build(vm, instancePow)},
      {build(vm, "toInt"), build(vm, instanceToInt)},
      {build(vm, "acos"), build(vm, instanceAcos)},
      {build(vm, "acosh"), build(vm, instanceAcosh)},
      {build(vm, "asin"), build(vm, instanceAsin)},
      {build(vm, "asinh"), build(vm, instanceAsinh)},
      {build(vm, "atan"), build(vm, instanceAtan)},
      {build(vm, "atanh"), build(vm, instanceAtanh)},
      {build(vm, "atan2"), build(vm, instanceAtan2)},
      {build(vm, "ceil"), build(vm, instanceCeil)},
      {build(vm, "cos"), build(vm, instanceCos)},
      {build(vm, "cosh"), build(vm, instanceCosh)},
      {build(vm, "exp"), build(vm, instanceExp)},
      {build(vm, "floor"), build(vm, instanceFloor)},
      {build(vm, "log"), build(vm, instanceLog)},
      {build(vm, "fMod"), build(vm, instanceFMod)},
      {build(vm, "round"), build(vm, instanceRound)},
      {build(vm, "sin"), build(vm, instanceSin)},
      {build(vm, "sinh"), build(vm, instanceSinh)},
      {build(vm, "sqrt"), build(vm, instanceSqrt)},
      {build(vm, "tan"), build(vm, instanceTan)},
      {build(vm, "tanh"), build(vm, instanceTanh)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModFloat::Is instanceIs;
  mozart::builtins::ModFloat::Divide instanceDivide;
  mozart::builtins::ModFloat::Pow instancePow;
  mozart::builtins::ModFloat::ToInt instanceToInt;
  mozart::builtins::ModFloat::Acos instanceAcos;
  mozart::builtins::ModFloat::Acosh instanceAcosh;
  mozart::builtins::ModFloat::Asin instanceAsin;
  mozart::builtins::ModFloat::Asinh instanceAsinh;
  mozart::builtins::ModFloat::Atan instanceAtan;
  mozart::builtins::ModFloat::Atanh instanceAtanh;
  mozart::builtins::ModFloat::Atan2 instanceAtan2;
  mozart::builtins::ModFloat::Ceil instanceCeil;
  mozart::builtins::ModFloat::Cos instanceCos;
  mozart::builtins::ModFloat::Cosh instanceCosh;
  mozart::builtins::ModFloat::Exp instanceExp;
  mozart::builtins::ModFloat::Floor instanceFloor;
  mozart::builtins::ModFloat::Log instanceLog;
  mozart::builtins::ModFloat::FMod instanceFMod;
  mozart::builtins::ModFloat::Round instanceRound;
  mozart::builtins::ModFloat::Sin instanceSin;
  mozart::builtins::ModFloat::Sinh instanceSinh;
  mozart::builtins::ModFloat::Sqrt instanceSqrt;
  mozart::builtins::ModFloat::Tan instanceTan;
  mozart::builtins::ModFloat::Tanh instanceTanh;
};
void registerBuiltinModFloat(VM vm) {
  auto module = std::make_shared<ModFloat>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModForeignPointer: public BuiltinModule {
public:
  ModForeignPointer(VM vm): BuiltinModule(vm, "ForeignPointer") {
    instanceIs.setModuleName("ForeignPointer");
    instanceToInt.setModuleName("ForeignPointer");

    UnstableField fields[] = {
      {build(vm, "is"), build(vm, instanceIs)},
      {build(vm, "toInt"), build(vm, instanceToInt)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModForeignPointer::Is instanceIs;
  mozart::builtins::ModForeignPointer::ToInt instanceToInt;
};
void registerBuiltinModForeignPointer(VM vm) {
  auto module = std::make_shared<ModForeignPointer>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModGNode: public BuiltinModule {
public:
  ModGNode(VM vm): BuiltinModule(vm, "GNode") {
    instanceGlobalize.setModuleName("GNode");
    instanceLoad.setModuleName("GNode");
    instanceGetValue.setModuleName("GNode");
    instanceGetProto.setModuleName("GNode");
    instanceGetUUID.setModuleName("GNode");

    UnstableField fields[] = {
      {build(vm, "globalize"), build(vm, instanceGlobalize)},
      {build(vm, "load"), build(vm, instanceLoad)},
      {build(vm, "getValue"), build(vm, instanceGetValue)},
      {build(vm, "getProto"), build(vm, instanceGetProto)},
      {build(vm, "getUUID"), build(vm, instanceGetUUID)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModGNode::Globalize instanceGlobalize;
  mozart::builtins::ModGNode::Load instanceLoad;
  mozart::builtins::ModGNode::GetValue instanceGetValue;
  mozart::builtins::ModGNode::GetProto instanceGetProto;
  mozart::builtins::ModGNode::GetUUID instanceGetUUID;
};
void registerBuiltinModGNode(VM vm) {
  auto module = std::make_shared<ModGNode>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModLiteral: public BuiltinModule {
public:
  ModLiteral(VM vm): BuiltinModule(vm, "Literal") {
    instanceIs.setModuleName("Literal");

    UnstableField fields[] = {
      {build(vm, "is"), build(vm, instanceIs)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModLiteral::Is instanceIs;
};
void registerBuiltinModLiteral(VM vm) {
  auto module = std::make_shared<ModLiteral>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModName: public BuiltinModule {
public:
  ModName(VM vm): BuiltinModule(vm, "Name") {
    instanceNew.setModuleName("Name");
    instanceNewWithUUID.setModuleName("Name");
    instanceNewUnique.setModuleName("Name");
    instanceNewNamed.setModuleName("Name");
    instanceNewNamedWithUUID.setModuleName("Name");
    instanceIs.setModuleName("Name");

    UnstableField fields[] = {
      {build(vm, "new"), build(vm, instanceNew)},
      {build(vm, "newWithUUID"), build(vm, instanceNewWithUUID)},
      {build(vm, "newUnique"), build(vm, instanceNewUnique)},
      {build(vm, "newNamed"), build(vm, instanceNewNamed)},
      {build(vm, "newNamedWithUUID"), build(vm, instanceNewNamedWithUUID)},
      {build(vm, "is"), build(vm, instanceIs)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModName::New instanceNew;
  mozart::builtins::ModName::NewWithUUID instanceNewWithUUID;
  mozart::builtins::ModName::NewUnique instanceNewUnique;
  mozart::builtins::ModName::NewNamed instanceNewNamed;
  mozart::builtins::ModName::NewNamedWithUUID instanceNewNamedWithUUID;
  mozart::builtins::ModName::Is instanceIs;
};
void registerBuiltinModName(VM vm) {
  auto module = std::make_shared<ModName>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModNumber: public BuiltinModule {
public:
  ModNumber(VM vm): BuiltinModule(vm, "Number") {
    instanceIs.setModuleName("Number");
    instanceOpposite.setModuleName("Number");
    instanceAdd.setModuleName("Number");
    instanceSubtract.setModuleName("Number");
    instanceMultiply.setModuleName("Number");
    instanceAbs.setModuleName("Number");

    UnstableField fields[] = {
      {build(vm, "is"), build(vm, instanceIs)},
      {build(vm, "~"), build(vm, instanceOpposite)},
      {build(vm, "+"), build(vm, instanceAdd)},
      {build(vm, "-"), build(vm, instanceSubtract)},
      {build(vm, "*"), build(vm, instanceMultiply)},
      {build(vm, "abs"), build(vm, instanceAbs)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModNumber::Is instanceIs;
  mozart::builtins::ModNumber::Opposite instanceOpposite;
  mozart::builtins::ModNumber::Add instanceAdd;
  mozart::builtins::ModNumber::Subtract instanceSubtract;
  mozart::builtins::ModNumber::Multiply instanceMultiply;
  mozart::builtins::ModNumber::Abs instanceAbs;
};
void registerBuiltinModNumber(VM vm) {
  auto module = std::make_shared<ModNumber>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModObject: public BuiltinModule {
public:
  ModObject(VM vm): BuiltinModule(vm, "Object") {
    instanceNew.setModuleName("Object");
    instanceIs.setModuleName("Object");
    instanceGetClass.setModuleName("Object");
    instanceAttrGet.setModuleName("Object");
    instanceAttrPut.setModuleName("Object");
    instanceAttrExchangeFun.setModuleName("Object");
    instanceCellOrAttrGet.setModuleName("Object");
    instanceCellOrAttrPut.setModuleName("Object");
    instanceCellOrAttrExchangeFun.setModuleName("Object");

    UnstableField fields[] = {
      {build(vm, "new"), build(vm, instanceNew)},
      {build(vm, "is"), build(vm, instanceIs)},
      {build(vm, "getClass"), build(vm, instanceGetClass)},
      {build(vm, "attrGet"), build(vm, instanceAttrGet)},
      {build(vm, "attrPut"), build(vm, instanceAttrPut)},
      {build(vm, "attrExchangeFun"), build(vm, instanceAttrExchangeFun)},
      {build(vm, "cellOrAttrGet"), build(vm, instanceCellOrAttrGet)},
      {build(vm, "cellOrAttrPut"), build(vm, instanceCellOrAttrPut)},
      {build(vm, "cellOrAttrExchangeFun"), build(vm, instanceCellOrAttrExchangeFun)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModObject::New instanceNew;
  mozart::builtins::ModObject::Is instanceIs;
  mozart::builtins::ModObject::GetClass instanceGetClass;
  mozart::builtins::ModObject::AttrGet instanceAttrGet;
  mozart::builtins::ModObject::AttrPut instanceAttrPut;
  mozart::builtins::ModObject::AttrExchangeFun instanceAttrExchangeFun;
  mozart::builtins::ModObject::CellOrAttrGet instanceCellOrAttrGet;
  mozart::builtins::ModObject::CellOrAttrPut instanceCellOrAttrPut;
  mozart::builtins::ModObject::CellOrAttrExchangeFun instanceCellOrAttrExchangeFun;
};
void registerBuiltinModObject(VM vm) {
  auto module = std::make_shared<ModObject>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModPickle: public BuiltinModule {
public:
  ModPickle(VM vm): BuiltinModule(vm, "Pickle") {
    instancePack.setModuleName("Pickle");
    instanceUnpack.setModuleName("Pickle");
    instanceSave.setModuleName("Pickle");
    instanceLoad.setModuleName("Pickle");

    UnstableField fields[] = {
      {build(vm, "pack"), build(vm, instancePack)},
      {build(vm, "unpack"), build(vm, instanceUnpack)},
      {build(vm, "save"), build(vm, instanceSave)},
      {build(vm, "load"), build(vm, instanceLoad)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModPickle::Pack instancePack;
  mozart::builtins::ModPickle::Unpack instanceUnpack;
  mozart::builtins::ModPickle::Save instanceSave;
  mozart::builtins::ModPickle::Load instanceLoad;
};
void registerBuiltinModPickle(VM vm) {
  auto module = std::make_shared<ModPickle>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModPort: public BuiltinModule {
public:
  ModPort(VM vm): BuiltinModule(vm, "Port") {
    instanceNew.setModuleName("Port");
    instanceIs.setModuleName("Port");
    instanceSend.setModuleName("Port");
    instanceSendReceive.setModuleName("Port");

    UnstableField fields[] = {
      {build(vm, "new"), build(vm, instanceNew)},
      {build(vm, "is"), build(vm, instanceIs)},
      {build(vm, "send"), build(vm, instanceSend)},
      {build(vm, "sendRecv"), build(vm, instanceSendReceive)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModPort::New instanceNew;
  mozart::builtins::ModPort::Is instanceIs;
  mozart::builtins::ModPort::Send instanceSend;
  mozart::builtins::ModPort::SendReceive instanceSendReceive;
};
void registerBuiltinModPort(VM vm) {
  auto module = std::make_shared<ModPort>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModProcedure: public BuiltinModule {
public:
  ModProcedure(VM vm): BuiltinModule(vm, "Procedure") {
    instanceIs.setModuleName("Procedure");
    instanceArity.setModuleName("Procedure");
    instanceApply.setModuleName("Procedure");

    UnstableField fields[] = {
      {build(vm, "is"), build(vm, instanceIs)},
      {build(vm, "arity"), build(vm, instanceArity)},
      {build(vm, "apply"), build(vm, instanceApply)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModProcedure::Is instanceIs;
  mozart::builtins::ModProcedure::Arity instanceArity;
  mozart::builtins::ModProcedure::Apply instanceApply;
};
void registerBuiltinModProcedure(VM vm) {
  auto module = std::make_shared<ModProcedure>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModProperty: public BuiltinModule {
public:
  ModProperty(VM vm): BuiltinModule(vm, "Property") {
    instanceRegisterValue.setModuleName("Property");
    instanceRegisterConstant.setModuleName("Property");
    instanceGet.setModuleName("Property");
    instancePut.setModuleName("Property");

    UnstableField fields[] = {
      {build(vm, "registerValue"), build(vm, instanceRegisterValue)},
      {build(vm, "registerConstant"), build(vm, instanceRegisterConstant)},
      {build(vm, "get"), build(vm, instanceGet)},
      {build(vm, "put"), build(vm, instancePut)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModProperty::RegisterValue instanceRegisterValue;
  mozart::builtins::ModProperty::RegisterConstant instanceRegisterConstant;
  mozart::builtins::ModProperty::Get instanceGet;
  mozart::builtins::ModProperty::Put instancePut;
};
void registerBuiltinModProperty(VM vm) {
  auto module = std::make_shared<ModProperty>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModRecord: public BuiltinModule {
public:
  ModRecord(VM vm): BuiltinModule(vm, "Record") {
    instanceIs.setModuleName("Record");
    instanceLabel.setModuleName("Record");
    instanceWidth.setModuleName("Record");
    instanceArity.setModuleName("Record");
    instanceClone.setModuleName("Record");
    instanceWaitOr.setModuleName("Record");
    instanceMakeDynamic.setModuleName("Record");
    instanceTest.setModuleName("Record");
    instanceTestLabel.setModuleName("Record");
    instanceTestFeature.setModuleName("Record");
    instanceAdjoinAtIfHasFeature.setModuleName("Record");

    UnstableField fields[] = {
      {build(vm, "is"), build(vm, instanceIs)},
      {build(vm, "label"), build(vm, instanceLabel)},
      {build(vm, "width"), build(vm, instanceWidth)},
      {build(vm, "arity"), build(vm, instanceArity)},
      {build(vm, "clone"), build(vm, instanceClone)},
      {build(vm, "waitOr"), build(vm, instanceWaitOr)},
      {build(vm, "makeDynamic"), build(vm, instanceMakeDynamic)},
      {build(vm, "test"), build(vm, instanceTest)},
      {build(vm, "testLabel"), build(vm, instanceTestLabel)},
      {build(vm, "testFeature"), build(vm, instanceTestFeature)},
      {build(vm, "adjoinAtIfHasFeature"), build(vm, instanceAdjoinAtIfHasFeature)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModRecord::Is instanceIs;
  mozart::builtins::ModRecord::Label instanceLabel;
  mozart::builtins::ModRecord::Width instanceWidth;
  mozart::builtins::ModRecord::Arity instanceArity;
  mozart::builtins::ModRecord::Clone instanceClone;
  mozart::builtins::ModRecord::WaitOr instanceWaitOr;
  mozart::builtins::ModRecord::MakeDynamic instanceMakeDynamic;
  mozart::builtins::ModRecord::Test instanceTest;
  mozart::builtins::ModRecord::TestLabel instanceTestLabel;
  mozart::builtins::ModRecord::TestFeature instanceTestFeature;
  mozart::builtins::ModRecord::AdjoinAtIfHasFeature instanceAdjoinAtIfHasFeature;
};
void registerBuiltinModRecord(VM vm) {
  auto module = std::make_shared<ModRecord>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModReflection: public BuiltinModule {
public:
  ModReflection(VM vm): BuiltinModule(vm, "Reflection") {
    instanceNewReflectiveEntity.setModuleName("Reflection");
    instanceNewReflectiveVariable.setModuleName("Reflection");
    instanceIsReflectiveVariable.setModuleName("Reflection");
    instanceBindReflectiveVariable.setModuleName("Reflection");
    instanceGetStructuralBehavior.setModuleName("Reflection");
    instanceBecome.setModuleName("Reflection");

    UnstableField fields[] = {
      {build(vm, "newReflectiveEntity"), build(vm, instanceNewReflectiveEntity)},
      {build(vm, "newReflectiveVariable"), build(vm, instanceNewReflectiveVariable)},
      {build(vm, "isReflectiveVariable"), build(vm, instanceIsReflectiveVariable)},
      {build(vm, "bindReflectiveVariable"), build(vm, instanceBindReflectiveVariable)},
      {build(vm, "getStructuralBehavior"), build(vm, instanceGetStructuralBehavior)},
      {build(vm, "become"), build(vm, instanceBecome)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModReflection::NewReflectiveEntity instanceNewReflectiveEntity;
  mozart::builtins::ModReflection::NewReflectiveVariable instanceNewReflectiveVariable;
  mozart::builtins::ModReflection::IsReflectiveVariable instanceIsReflectiveVariable;
  mozart::builtins::ModReflection::BindReflectiveVariable instanceBindReflectiveVariable;
  mozart::builtins::ModReflection::GetStructuralBehavior instanceGetStructuralBehavior;
  mozart::builtins::ModReflection::Become instanceBecome;
};
void registerBuiltinModReflection(VM vm) {
  auto module = std::make_shared<ModReflection>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModSerializer: public BuiltinModule {
public:
  ModSerializer(VM vm): BuiltinModule(vm, "Serializer") {
    instanceNew.setModuleName("Serializer");
    instanceSerialize.setModuleName("Serializer");
    instanceExtractByLabels.setModuleName("Serializer");

    UnstableField fields[] = {
      {build(vm, "new"), build(vm, instanceNew)},
      {build(vm, "serialize"), build(vm, instanceSerialize)},
      {build(vm, "extractByLabels"), build(vm, instanceExtractByLabels)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModSerializer::New instanceNew;
  mozart::builtins::ModSerializer::Serialize instanceSerialize;
  mozart::builtins::ModSerializer::ExtractByLabels instanceExtractByLabels;
};
void registerBuiltinModSerializer(VM vm) {
  auto module = std::make_shared<ModSerializer>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModSpace: public BuiltinModule {
public:
  ModSpace(VM vm): BuiltinModule(vm, "Space") {
    instanceNew.setModuleName("Space");
    instanceIs.setModuleName("Space");
    instanceAsk.setModuleName("Space");
    instanceAskVerbose.setModuleName("Space");
    instanceMerge.setModuleName("Space");
    instanceClone.setModuleName("Space");
    instanceCommit.setModuleName("Space");
    instanceKill.setModuleName("Space");
    instanceInject.setModuleName("Space");
    instanceWaitStable.setModuleName("Space");
    instanceChoose.setModuleName("Space");

    UnstableField fields[] = {
      {build(vm, "new"), build(vm, instanceNew)},
      {build(vm, "is"), build(vm, instanceIs)},
      {build(vm, "ask"), build(vm, instanceAsk)},
      {build(vm, "askVerbose"), build(vm, instanceAskVerbose)},
      {build(vm, "merge"), build(vm, instanceMerge)},
      {build(vm, "clone"), build(vm, instanceClone)},
      {build(vm, "commit"), build(vm, instanceCommit)},
      {build(vm, "kill"), build(vm, instanceKill)},
      {build(vm, "inject"), build(vm, instanceInject)},
      {build(vm, "waitStable"), build(vm, instanceWaitStable)},
      {build(vm, "choose"), build(vm, instanceChoose)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModSpace::New instanceNew;
  mozart::builtins::ModSpace::Is instanceIs;
  mozart::builtins::ModSpace::Ask instanceAsk;
  mozart::builtins::ModSpace::AskVerbose instanceAskVerbose;
  mozart::builtins::ModSpace::Merge instanceMerge;
  mozart::builtins::ModSpace::Clone instanceClone;
  mozart::builtins::ModSpace::Commit instanceCommit;
  mozart::builtins::ModSpace::Kill instanceKill;
  mozart::builtins::ModSpace::Inject instanceInject;
  mozart::builtins::ModSpace::WaitStable instanceWaitStable;
  mozart::builtins::ModSpace::Choose instanceChoose;
};
void registerBuiltinModSpace(VM vm) {
  auto module = std::make_shared<ModSpace>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModSystem: public BuiltinModule {
public:
  ModSystem(VM vm): BuiltinModule(vm, "System") {
    instancePrintRepr.setModuleName("System");
    instanceGetRepr.setModuleName("System");
    instancePrintName.setModuleName("System");
    instancePrintVS.setModuleName("System");
    instanceGCDo.setModuleName("System");
    instanceEq.setModuleName("System");
    instanceNbSusps.setModuleName("System");
    instanceOnTopLevel.setModuleName("System");
    instanceExit.setModuleName("System");

    UnstableField fields[] = {
      {build(vm, "printRepr"), build(vm, instancePrintRepr)},
      {build(vm, "getRepr"), build(vm, instanceGetRepr)},
      {build(vm, "printName"), build(vm, instancePrintName)},
      {build(vm, "printVS"), build(vm, instancePrintVS)},
      {build(vm, "gcDo"), build(vm, instanceGCDo)},
      {build(vm, "eq"), build(vm, instanceEq)},
      {build(vm, "nbSusps"), build(vm, instanceNbSusps)},
      {build(vm, "onToplevel"), build(vm, instanceOnTopLevel)},
      {build(vm, "exit"), build(vm, instanceExit)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModSystem::PrintRepr instancePrintRepr;
  mozart::builtins::ModSystem::GetRepr instanceGetRepr;
  mozart::builtins::ModSystem::PrintName instancePrintName;
  mozart::builtins::ModSystem::PrintVS instancePrintVS;
  mozart::builtins::ModSystem::GCDo instanceGCDo;
  mozart::builtins::ModSystem::Eq instanceEq;
  mozart::builtins::ModSystem::NbSusps instanceNbSusps;
  mozart::builtins::ModSystem::OnTopLevel instanceOnTopLevel;
  mozart::builtins::ModSystem::Exit instanceExit;
};
void registerBuiltinModSystem(VM vm) {
  auto module = std::make_shared<ModSystem>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModThread: public BuiltinModule {
public:
  ModThread(VM vm): BuiltinModule(vm, "Thread") {
    instanceCreate.setModuleName("Thread");
    instanceIs.setModuleName("Thread");
    instanceThis.setModuleName("Thread");
    instanceGetPriority.setModuleName("Thread");
    instanceSetPriority.setModuleName("Thread");
    instanceInjectException.setModuleName("Thread");
    instanceSuspend.setModuleName("Thread");
    instanceResume.setModuleName("Thread");
    instanceIsSuspended.setModuleName("Thread");
    instanceState.setModuleName("Thread");

    UnstableField fields[] = {
      {build(vm, "create"), build(vm, instanceCreate)},
      {build(vm, "is"), build(vm, instanceIs)},
      {build(vm, "this"), build(vm, instanceThis)},
      {build(vm, "getPriority"), build(vm, instanceGetPriority)},
      {build(vm, "setPriority"), build(vm, instanceSetPriority)},
      {build(vm, "injectException"), build(vm, instanceInjectException)},
      {build(vm, "suspend"), build(vm, instanceSuspend)},
      {build(vm, "resume"), build(vm, instanceResume)},
      {build(vm, "isSuspended"), build(vm, instanceIsSuspended)},
      {build(vm, "state"), build(vm, instanceState)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModThread::Create instanceCreate;
  mozart::builtins::ModThread::Is instanceIs;
  mozart::builtins::ModThread::This instanceThis;
  mozart::builtins::ModThread::GetPriority instanceGetPriority;
  mozart::builtins::ModThread::SetPriority instanceSetPriority;
  mozart::builtins::ModThread::InjectException instanceInjectException;
  mozart::builtins::ModThread::Suspend instanceSuspend;
  mozart::builtins::ModThread::Resume instanceResume;
  mozart::builtins::ModThread::IsSuspended instanceIsSuspended;
  mozart::builtins::ModThread::State instanceState;
};
void registerBuiltinModThread(VM vm) {
  auto module = std::make_shared<ModThread>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModTime: public BuiltinModule {
public:
  ModTime(VM vm): BuiltinModule(vm, "Time") {
    instanceAlarm.setModuleName("Time");
    instanceGetReferenceTime.setModuleName("Time");
    instanceGetMonotonicTime.setModuleName("Time");

    UnstableField fields[] = {
      {build(vm, "alarm"), build(vm, instanceAlarm)},
      {build(vm, "getReferenceTime"), build(vm, instanceGetReferenceTime)},
      {build(vm, "getMonotonicTime"), build(vm, instanceGetMonotonicTime)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModTime::Alarm instanceAlarm;
  mozart::builtins::ModTime::GetReferenceTime instanceGetReferenceTime;
  mozart::builtins::ModTime::GetMonotonicTime instanceGetMonotonicTime;
};
void registerBuiltinModTime(VM vm) {
  auto module = std::make_shared<ModTime>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModTuple: public BuiltinModule {
public:
  ModTuple(VM vm): BuiltinModule(vm, "Tuple") {
    instanceMake.setModuleName("Tuple");
    instanceIs.setModuleName("Tuple");

    UnstableField fields[] = {
      {build(vm, "make"), build(vm, instanceMake)},
      {build(vm, "is"), build(vm, instanceIs)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModTuple::Make instanceMake;
  mozart::builtins::ModTuple::Is instanceIs;
};
void registerBuiltinModTuple(VM vm) {
  auto module = std::make_shared<ModTuple>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModValue: public BuiltinModule {
public:
  ModValue(VM vm): BuiltinModule(vm, "Value") {
    instanceDot.setModuleName("Value");
    instanceDotAssign.setModuleName("Value");
    instanceDotExchange.setModuleName("Value");
    instanceCatAccess.setModuleName("Value");
    instanceCatAssign.setModuleName("Value");
    instanceCatExchange.setModuleName("Value");
    instanceCatAccessOO.setModuleName("Value");
    instanceCatAssignOO.setModuleName("Value");
    instanceCatExchangeOO.setModuleName("Value");
    instanceEqEq.setModuleName("Value");
    instanceNotEqEq.setModuleName("Value");
    instanceWait.setModuleName("Value");
    instanceWaitQuiet.setModuleName("Value");
    instanceWaitNeeded.setModuleName("Value");
    instanceMakeNeeded.setModuleName("Value");
    instanceIsFree.setModuleName("Value");
    instanceIsKinded.setModuleName("Value");
    instanceIsFuture.setModuleName("Value");
    instanceIsFailed.setModuleName("Value");
    instanceIsDet.setModuleName("Value");
    instanceStatus.setModuleName("Value");
    instanceTypeOf.setModuleName("Value");
    instanceIsNeeded.setModuleName("Value");
    instanceLowerEqual.setModuleName("Value");
    instanceLowerThan.setModuleName("Value");
    instanceGreaterEqual.setModuleName("Value");
    instanceGreaterThan.setModuleName("Value");
    instanceHasFeature.setModuleName("Value");
    instanceCondSelect.setModuleName("Value");
    instanceMakeFailed.setModuleName("Value");
    instanceMakeReadOnly.setModuleName("Value");
    instanceNewReadOnly.setModuleName("Value");
    instanceBindReadOnly.setModuleName("Value");

    UnstableField fields[] = {
      {build(vm, "."), build(vm, instanceDot)},
      {build(vm, "dotAssign"), build(vm, instanceDotAssign)},
      {build(vm, "dotExchange"), build(vm, instanceDotExchange)},
      {build(vm, "catAccess"), build(vm, instanceCatAccess)},
      {build(vm, "catAssign"), build(vm, instanceCatAssign)},
      {build(vm, "catExchange"), build(vm, instanceCatExchange)},
      {build(vm, "catAccessOO"), build(vm, instanceCatAccessOO)},
      {build(vm, "catAssignOO"), build(vm, instanceCatAssignOO)},
      {build(vm, "catExchangeOO"), build(vm, instanceCatExchangeOO)},
      {build(vm, "=="), build(vm, instanceEqEq)},
      {build(vm, "\\="), build(vm, instanceNotEqEq)},
      {build(vm, "wait"), build(vm, instanceWait)},
      {build(vm, "waitQuiet"), build(vm, instanceWaitQuiet)},
      {build(vm, "waitNeeded"), build(vm, instanceWaitNeeded)},
      {build(vm, "makeNeeded"), build(vm, instanceMakeNeeded)},
      {build(vm, "isFree"), build(vm, instanceIsFree)},
      {build(vm, "isKinded"), build(vm, instanceIsKinded)},
      {build(vm, "isFuture"), build(vm, instanceIsFuture)},
      {build(vm, "isFailed"), build(vm, instanceIsFailed)},
      {build(vm, "isDet"), build(vm, instanceIsDet)},
      {build(vm, "status"), build(vm, instanceStatus)},
      {build(vm, "type"), build(vm, instanceTypeOf)},
      {build(vm, "isNeeded"), build(vm, instanceIsNeeded)},
      {build(vm, "=<"), build(vm, instanceLowerEqual)},
      {build(vm, "<"), build(vm, instanceLowerThan)},
      {build(vm, ">="), build(vm, instanceGreaterEqual)},
      {build(vm, ">"), build(vm, instanceGreaterThan)},
      {build(vm, "hasFeature"), build(vm, instanceHasFeature)},
      {build(vm, "condSelect"), build(vm, instanceCondSelect)},
      {build(vm, "failedValue"), build(vm, instanceMakeFailed)},
      {build(vm, "readOnly"), build(vm, instanceMakeReadOnly)},
      {build(vm, "newReadOnly"), build(vm, instanceNewReadOnly)},
      {build(vm, "bindReadOnly"), build(vm, instanceBindReadOnly)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModValue::Dot instanceDot;
  mozart::builtins::ModValue::DotAssign instanceDotAssign;
  mozart::builtins::ModValue::DotExchange instanceDotExchange;
  mozart::builtins::ModValue::CatAccess instanceCatAccess;
  mozart::builtins::ModValue::CatAssign instanceCatAssign;
  mozart::builtins::ModValue::CatExchange instanceCatExchange;
  mozart::builtins::ModValue::CatAccessOO instanceCatAccessOO;
  mozart::builtins::ModValue::CatAssignOO instanceCatAssignOO;
  mozart::builtins::ModValue::CatExchangeOO instanceCatExchangeOO;
  mozart::builtins::ModValue::EqEq instanceEqEq;
  mozart::builtins::ModValue::NotEqEq instanceNotEqEq;
  mozart::builtins::ModValue::Wait instanceWait;
  mozart::builtins::ModValue::WaitQuiet instanceWaitQuiet;
  mozart::builtins::ModValue::WaitNeeded instanceWaitNeeded;
  mozart::builtins::ModValue::MakeNeeded instanceMakeNeeded;
  mozart::builtins::ModValue::IsFree instanceIsFree;
  mozart::builtins::ModValue::IsKinded instanceIsKinded;
  mozart::builtins::ModValue::IsFuture instanceIsFuture;
  mozart::builtins::ModValue::IsFailed instanceIsFailed;
  mozart::builtins::ModValue::IsDet instanceIsDet;
  mozart::builtins::ModValue::Status instanceStatus;
  mozart::builtins::ModValue::TypeOf instanceTypeOf;
  mozart::builtins::ModValue::IsNeeded instanceIsNeeded;
  mozart::builtins::ModValue::LowerEqual instanceLowerEqual;
  mozart::builtins::ModValue::LowerThan instanceLowerThan;
  mozart::builtins::ModValue::GreaterEqual instanceGreaterEqual;
  mozart::builtins::ModValue::GreaterThan instanceGreaterThan;
  mozart::builtins::ModValue::HasFeature instanceHasFeature;
  mozart::builtins::ModValue::CondSelect instanceCondSelect;
  mozart::builtins::ModValue::MakeFailed instanceMakeFailed;
  mozart::builtins::ModValue::MakeReadOnly instanceMakeReadOnly;
  mozart::builtins::ModValue::NewReadOnly instanceNewReadOnly;
  mozart::builtins::ModValue::BindReadOnly instanceBindReadOnly;
};
void registerBuiltinModValue(VM vm) {
  auto module = std::make_shared<ModValue>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModVirtualByteString: public BuiltinModule {
public:
  ModVirtualByteString(VM vm): BuiltinModule(vm, "VirtualByteString") {
    instanceIs.setModuleName("VirtualByteString");
    instanceToCompactByteString.setModuleName("VirtualByteString");
    instanceToByteList.setModuleName("VirtualByteString");
    instanceLength.setModuleName("VirtualByteString");

    UnstableField fields[] = {
      {build(vm, "is"), build(vm, instanceIs)},
      {build(vm, "toCompactByteString"), build(vm, instanceToCompactByteString)},
      {build(vm, "toByteList"), build(vm, instanceToByteList)},
      {build(vm, "length"), build(vm, instanceLength)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModVirtualByteString::Is instanceIs;
  mozart::builtins::ModVirtualByteString::ToCompactByteString instanceToCompactByteString;
  mozart::builtins::ModVirtualByteString::ToByteList instanceToByteList;
  mozart::builtins::ModVirtualByteString::Length instanceLength;
};
void registerBuiltinModVirtualByteString(VM vm) {
  auto module = std::make_shared<ModVirtualByteString>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModWeakReference: public BuiltinModule {
public:
  ModWeakReference(VM vm): BuiltinModule(vm, "WeakReference") {
    instanceNew.setModuleName("WeakReference");
    instanceIs.setModuleName("WeakReference");
    instanceGet.setModuleName("WeakReference");

    UnstableField fields[] = {
      {build(vm, "new"), build(vm, instanceNew)},
      {build(vm, "is"), build(vm, instanceIs)},
      {build(vm, "get"), build(vm, instanceGet)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::builtins::ModWeakReference::New instanceNew;
  mozart::builtins::ModWeakReference::Is instanceIs;
  mozart::builtins::ModWeakReference::Get instanceGet;
};
void registerBuiltinModWeakReference(VM vm) {
  auto module = std::make_shared<ModWeakReference>(vm);
  vm->registerBuiltinModule(module);
}

}
