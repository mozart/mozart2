// Copyright © 2026, Université catholique de Louvain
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

#ifndef MOZART_BOOSTENVUDP_DECL_H
#define MOZART_BOOSTENVUDP_DECL_H

#include <mozart.hh>

#include "boostenvutils-decl.hh"

namespace mozart { namespace boostenv {

///////////////
// UDPSocket //
///////////////

// An IPv4 datagram socket.  Each send and receive operation owns its buffer,
// so that several operations may be pending on the same socket.
class UDPSocket: public std::enable_shared_from_this<UDPSocket> {
public:
  typedef boost::asio::ip::udp udp;
  typedef std::shared_ptr<UDPSocket> pointer;
  typedef std::shared_ptr<std::vector<char>> buffer;

  static pointer create(BoostEnvironment& env, VMIdentifier vm) {
    // Cannot use make_shared as constructor is private
    return pointer(new UDPSocket(env, vm));
  }

public:
  udp::socket& socket() {
    return _socket;
  }

  // Resolve host and port, then send data as one datagram.  Bind the
  // status node to the number of bytes sent.
  inline
  void startAsyncSendTo(const std::string& host, const std::string& service,
                        const buffer& data,
                        boost::asio::socket_base::message_flags flags,
                        const ProtectedNode& statusNode);

  // Receive one datagram, truncated to maxSize bytes.  Bind the status node
  // to succeeded(Count Head Host Port), where Head is the list of the bytes
  // received ending with the tail node.
  inline
  void startAsyncReceiveFrom(size_t maxSize,
                             boost::asio::socket_base::message_flags flags,
                             const ProtectedNode& tailNode,
                             const ProtectedNode& statusNode);

private:
  inline
  UDPSocket(BoostEnvironment& env, VMIdentifier vm);

private:
  BoostEnvironment& env;
  VMIdentifier vm;
  udp::socket _socket;
  udp::resolver _resolver;
};

} }

#endif // MOZART_BOOSTENVUDP_DECL_H
