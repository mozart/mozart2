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

#ifndef MOZART_BOOSTENVUDP_H
#define MOZART_BOOSTENVUDP_H

#include "boostenvudp-decl.hh"

#include "boostenv-decl.hh"

#ifndef MOZART_GENERATOR

namespace mozart { namespace boostenv {

///////////////
// UDPSocket //
///////////////

UDPSocket::UDPSocket(BoostEnvironment& env, VMIdentifier vm):
  env(env), vm(vm), _socket(env.io_context, udp::v4()),
  _resolver(env.io_context) {
}

void UDPSocket::startAsyncSendTo(
  const std::string& host, const std::string& service, const buffer& data,
  boost::asio::socket_base::message_flags flags,
  const ProtectedNode& statusNode) {

  pointer self = shared_from_this();

  auto sendHandler = [=] (const boost::system::error_code& error,
                          size_t bytes_transferred) {
    env.postVMEvent(vm, [=] (BoostVM& boostVM) {
      if (!error) {
        boostVM.bindAndReleaseAsyncIOFeedbackNode(
          statusNode, bytes_transferred);
      } else {
        boostVM.raiseAndReleaseAsyncIOFeedbackNode(
          statusNode, "socket", "sendTo", error.value());
      }
    });
    // Keep the socket and the data alive until the datagram is sent
    (void) self; (void) data;
  };

  auto resolveHandler = [=] (const boost::system::error_code& error,
                             udp::resolver::results_type endpoints) {
    if (!error && !endpoints.empty()) {
      self->_socket.async_send_to(boost::asio::buffer(*data),
                                  endpoints.begin()->endpoint(), flags,
                                  sendHandler);
    } else {
      int errnum = error ? error.value() : 0;
      env.postVMEvent(vm, [=] (BoostVM& boostVM) {
        boostVM.raiseAndReleaseAsyncIOFeedbackNode(
          statusNode, "socket", "resolve", errnum);
      });
    }
  };

  _resolver.async_resolve(udp::v4(), host, service,
                          udp::resolver::numeric_service, resolveHandler);
}

void UDPSocket::startAsyncReceiveFrom(
  size_t maxSize, boost::asio::socket_base::message_flags flags,
  const ProtectedNode& tailNode, const ProtectedNode& statusNode) {

  pointer self = shared_from_this();
  buffer data = std::make_shared<std::vector<char>>(maxSize);
  auto sender = std::make_shared<udp::endpoint>();

  auto handler = [=] (const boost::system::error_code& error,
                      size_t bytes_transferred) {
    env.postVMEvent(vm, [=] (BoostVM& boostVM) {
      // A datagram larger than the buffer is truncated, as recvfrom(2) does
      // on POSIX systems; Windows reports it as message_size.
      if (!error || error == boost::asio::error::message_size) {
        VM vm = boostVM.vm;
        size_t count = error ? data->size() : bytes_transferred;

        UnstableNode head(vm, *tailNode);
        for (size_t i = count; i > 0; i--)
          head = buildCons(vm, (nativeint) (unsigned char) (*data)[i-1],
                           std::move(head));

        UnstableNode host = String::build(
          vm, newLString(vm, sender->address().to_string()));

        boostVM.bindAndReleaseAsyncIOFeedbackNode(
          statusNode, "succeeded", count, std::move(head), std::move(host),
          (nativeint) sender->port());
      } else {
        boostVM.raiseAndReleaseAsyncIOFeedbackNode(
          statusNode, "socket", "receiveFrom", error.value());
      }

      boostVM.releaseAsyncIONode(tailNode);
    });
    // Keep the socket alive until the datagram is received
    (void) self;
  };

  _socket.async_receive_from(boost::asio::buffer(*data), *sender, flags,
                             handler);
}

} }

#endif

#endif // MOZART_BOOSTENVUDP_H
