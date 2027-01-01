// Copyright © 2014, Université catholique de Louvain
// All rights reserved.
//
// Redistribution and use in source and binary forms, with or without
// modification, are permitted provided that the following conditions are met:
//
// *  Redistributions of source code must retain the above copyright notice,
//    this list of conditions and the following disclaimer.
// *  Redistributions in binary form must reproduce the above copyright notice,
//    this list of conditions and the following disclaimer in the documentation
//    and/or other materials provided with the distribution.
//
// THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
// AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
// IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
// ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
// LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
// CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
// SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
// INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
// CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
// ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
// POSSIBILITY OF SUCH DAMAGE.

#ifndef MOZART_MODPICKLE_H
#define MOZART_MODPICKLE_H

#include "../mozartcore.hh"

#include <cerrno>
#include <cstring>
#include <fstream>

#ifndef MOZART_GENERATOR

namespace mozart {

namespace builtins {

///////////////////
// Pickle module //
///////////////////

class ModPickle: public Module {
private:
  // Raise the same exception as the OS module, with the name of the file.
  // Raising does not run destructors: close the file before.
  static void MOZART_NORETURN raiseFileError(VM vm, const char* function,
                                             int errnum, RichNode fileNameVS) {
    atom_t description;
    {
      std::string text;
      ozVSGet(vm, fileNameVS, ozVSLengthForBuffer(vm, fileNameVS), text);
      text = std::string(errnum == 0 ? "No data" : std::strerror(errnum)) +
        ": " + text;
      description = vm->getAtom(text);
    }
    raiseSystem(vm, "os", "os", function, (nativeint) errnum, description);
  }

public:
  ModPickle(): Module("Pickle") {}

  class Pack: public Builtin<Pack> {
  public:
    Pack(): Builtin("pack") {}

    static void call(VM vm, In value, In temporaryReplacement, Out result) {
      std::ostringstream buf;
      pickle(vm, value, temporaryReplacement, buf);
      std::string str = buf.str();
      auto bytes = newLString(vm,
        reinterpret_cast<const unsigned char*>(str.data()), str.size());
      result = ByteString::build(vm, bytes);
    }
  };

  class Unpack: public Builtin<Unpack> {
  public:
    Unpack(): Builtin("unpack") {}

    static void call(VM vm, In vbs, Out result) {
      // VBS to vector<unsigned char>
      size_t bufSize = ozVBSLengthForBuffer(vm, vbs);
      std::vector<unsigned char> buffer;
      ozVBSGet(vm, vbs, bufSize, buffer);

      // unpickle
      std::string str(buffer.begin(), buffer.end());
      std::istringstream input(str);
      result = unpickle(vm, input);
    }
  };

  class Save: public Builtin<Save> {
  public:
    Save(): Builtin("save") {}

    static void call(VM vm, In value, In temporaryReplacement, In fileNameVS) {
      size_t fileNameSize = ozVSLengthForBuffer(vm, fileNameVS);
      const char* failed = nullptr;
      int errnum = 0;
      {
        std::string fileName;
        ozVSGet(vm, fileNameVS, fileNameSize, fileName);

        errno = 0;
        std::ofstream file(fileName, std::ios_base::binary);
        if (!file.is_open()) {
          failed = "open";
        } else {
          pickle(vm, value, temporaryReplacement, file);
          errno = 0;
          file.close();
          if (!file)
            failed = "write";
        }
        errnum = errno;
      }
      if (failed != nullptr)
        raiseFileError(vm, failed, errnum != 0 ? errnum : EIO, fileNameVS);
    }
  };

  class Load: public Builtin<Load> {
  public:
    Load(): Builtin("load") {}

    static void call(VM vm, In fileNameVS, Out result) {
      size_t fileNameSize = ozVSLengthForBuffer(vm, fileNameVS);
      const char* failed = nullptr;
      int errnum = 0;
      {
        std::string fileName;
        ozVSGet(vm, fileNameVS, fileNameSize, fileName);

        errno = 0;
        std::ifstream file(fileName, std::ios_base::binary);
        if (!file.is_open()) {
          failed = "open";
          errnum = errno != 0 ? errno : EIO;
        } else if (file.peek() == std::ifstream::traits_type::eof()) {
          // An empty file, or a folder, which some systems can open
          failed = "read";
          errnum = errno;
        } else {
          result = unpickle(vm, file);
        }
      }
      if (failed != nullptr)
        raiseFileError(vm, failed, errnum, fileNameVS);
    }
  };
};

}

}

#endif // MOZART_GENERATOR

#endif // MOZART_MODPICKLE_H
