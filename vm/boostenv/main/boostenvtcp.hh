// Copyright © 2011, Université catholique de Louvain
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

#ifndef MOZART_BOOSTENVTCP_H
#define MOZART_BOOSTENVTCP_H

#include "boostenvtcp-decl.hh"

#include "boostenv-decl.hh"

#ifndef MOZART_GENERATOR

namespace mozart { namespace boostenv {

///////////////////
// TCPConnection //
///////////////////

TCPConnection::TCPConnection(BoostEnvironment& env, VMIdentifier vm):
  BaseSocketConnection(env, vm), _resolver(env.io_context) {
}

void TCPConnection::startAsyncConnect(std::string host, std::string service,
                                      const ProtectedNode& statusNode) {
  pointer self = shared_from_this();

  auto resolveHandler = [=] (const boost::system::error_code& error,
                             protocol::resolver::results_type endpoints) {
    if (!error) {
      auto connectHandler = [=] (const boost::system::error_code& error,
                                 const protocol::endpoint& selected_endpoint) {
        if (!error) {
          env.postVMEvent(vm, [=] (BoostVM& boostVM) {
            boostVM.bindAndReleaseAsyncIOFeedbackNode(
              statusNode, build(boostVM.vm, self));
          });
        } else {
          env.postVMEvent(vm, [=] (BoostVM& boostVM) {
            boostVM.raiseAndReleaseAsyncIOFeedbackNode(
              statusNode, "socket", "connect", error.value());
          });
        }
      };

      boost::asio::async_connect(socket(), endpoints, connectHandler);
    } else {
      env.postVMEvent(vm, [=] (BoostVM& boostVM) {
        boostVM.raiseAndReleaseAsyncIOFeedbackNode(
          statusNode, "socket", "resolve", error.value());
      });
    }
  };

  _resolver.async_resolve(host, service, resolveHandler);
}

/////////////////
// TCPAcceptor //
/////////////////

TCPAcceptor::TCPAcceptor(BoostEnvironment& env, VMIdentifier vm,
                         const tcp::endpoint& endpoint):
  env(env), vm(vm), _acceptor(env.io_context, endpoint) {
}

void TCPAcceptor::startAsyncAccept(const ProtectedNode& connectionNode) {
  TCPConnection::pointer connection = TCPConnection::create(env, vm);

  // When the VM terminates, it destroys this acceptor.  That cancels the
  // operation, and the handler then runs without the acceptor: it must not use
  // this.  It must not keep the acceptor alive either: the operation would
  // never be cancelled, and the IO thread would wait for it forever.
  std::weak_ptr<TCPAcceptor> weakSelf = shared_from_this();
  BoostEnvironment& env = this->env;
  VMIdentifier vm = this->vm;

  auto handler = [&env, vm, weakSelf, connection, connectionNode] (
      const boost::system::error_code& error) {
    if (!error) {
      env.postVMEvent(vm, [=] (BoostVM& boostVM) {
        boostVM.bindAndReleaseAsyncIOFeedbackNode(
          connectionNode, build(boostVM.vm, connection));
      });
    } else if (error == boost::asio::error::operation_aborted) {
      env.postVMEvent(vm, [=] (BoostVM& boostVM) {
        boostVM.releaseAsyncIONode(connectionNode);
      });
    } else if (pointer self = weakSelf.lock()) {
      // Try again
      self->startAsyncAccept(connectionNode);
    }
  };

  acceptor().async_accept(connection->socket(), handler);
}

boost::system::error_code TCPAcceptor::cancel() {
  boost::system::error_code error;
  _acceptor.cancel(error);
  return error;
}

boost::system::error_code TCPAcceptor::close() {
  boost::system::error_code error;
  _acceptor.close(error);
  return error;
}

} }

#endif

#endif // MOZART_BOOSTENVTCP_H
