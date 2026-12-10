
namespace biref {
using namespace ::mozart;

class ModOS: public BuiltinModule {
public:
  ModOS(VM vm): BuiltinModule(vm, "OS") {
    instanceBootURLLoad.setModuleName("OS");
    instanceRand.setModuleName("OS");
    instanceSrand.setModuleName("OS");
    instanceRandLimits.setModuleName("OS");
    instanceGetEnv.setModuleName("OS");
    instancePutEnv.setModuleName("OS");
    instanceGetDir.setModuleName("OS");
    instanceGetCWD.setModuleName("OS");
    instanceChDir.setModuleName("OS");
    instanceTmpnam.setModuleName("OS");
    instanceFopen.setModuleName("OS");
    instanceFread.setModuleName("OS");
    instanceFwrite.setModuleName("OS");
    instanceFseek.setModuleName("OS");
    instanceFclose.setModuleName("OS");
    instanceStdin.setModuleName("OS");
    instanceStdout.setModuleName("OS");
    instanceStderr.setModuleName("OS");
    instanceSystem.setModuleName("OS");
    instanceTCPAcceptorCreate.setModuleName("OS");
    instanceTCPAcceptorPort.setModuleName("OS");
    instanceTCPAccept.setModuleName("OS");
    instanceTCPCancelAccept.setModuleName("OS");
    instanceTCPAcceptorClose.setModuleName("OS");
    instanceTCPConnect.setModuleName("OS");
    instanceTCPConnectionRead.setModuleName("OS");
    instanceTCPConnectionWrite.setModuleName("OS");
    instanceTCPConnectionShutdown.setModuleName("OS");
    instanceTCPConnectionPeer.setModuleName("OS");
    instanceTCPConnectionClose.setModuleName("OS");
    instanceUDPSocketCreate.setModuleName("OS");
    instanceUDPSocketBind.setModuleName("OS");
    instanceUDPSocketPort.setModuleName("OS");
    instanceUDPSocketSendTo.setModuleName("OS");
    instanceUDPSocketReceiveFrom.setModuleName("OS");
    instanceUDPSocketClose.setModuleName("OS");
    instanceExec.setModuleName("OS");
    instancePipe.setModuleName("OS");
    instancePipeConnectionRead.setModuleName("OS");
    instancePipeConnectionWrite.setModuleName("OS");
    instancePipeConnectionShutdown.setModuleName("OS");
    instancePipeConnectionClose.setModuleName("OS");
    instanceGetPID.setModuleName("OS");
    instanceGetHostByName.setModuleName("OS");
    instanceUName.setModuleName("OS");

    UnstableField fields[] = {
      {build(vm, "bootURLLoad"), build(vm, instanceBootURLLoad)},
      {build(vm, "rand"), build(vm, instanceRand)},
      {build(vm, "srand"), build(vm, instanceSrand)},
      {build(vm, "randLimits"), build(vm, instanceRandLimits)},
      {build(vm, "getEnv"), build(vm, instanceGetEnv)},
      {build(vm, "putEnv"), build(vm, instancePutEnv)},
      {build(vm, "getDir"), build(vm, instanceGetDir)},
      {build(vm, "getCWD"), build(vm, instanceGetCWD)},
      {build(vm, "chDir"), build(vm, instanceChDir)},
      {build(vm, "tmpnam"), build(vm, instanceTmpnam)},
      {build(vm, "fopen"), build(vm, instanceFopen)},
      {build(vm, "fread"), build(vm, instanceFread)},
      {build(vm, "fwrite"), build(vm, instanceFwrite)},
      {build(vm, "fseek"), build(vm, instanceFseek)},
      {build(vm, "fclose"), build(vm, instanceFclose)},
      {build(vm, "stdin"), build(vm, instanceStdin)},
      {build(vm, "stdout"), build(vm, instanceStdout)},
      {build(vm, "stderr"), build(vm, instanceStderr)},
      {build(vm, "system"), build(vm, instanceSystem)},
      {build(vm, "tcpAcceptorCreate"), build(vm, instanceTCPAcceptorCreate)},
      {build(vm, "tcpAcceptorPort"), build(vm, instanceTCPAcceptorPort)},
      {build(vm, "tcpAccept"), build(vm, instanceTCPAccept)},
      {build(vm, "tcpCancelAccept"), build(vm, instanceTCPCancelAccept)},
      {build(vm, "tcpAcceptorClose"), build(vm, instanceTCPAcceptorClose)},
      {build(vm, "tcpConnect"), build(vm, instanceTCPConnect)},
      {build(vm, "tcpConnectionRead"), build(vm, instanceTCPConnectionRead)},
      {build(vm, "tcpConnectionWrite"), build(vm, instanceTCPConnectionWrite)},
      {build(vm, "tcpConnectionShutdown"), build(vm, instanceTCPConnectionShutdown)},
      {build(vm, "tcpConnectionPeer"), build(vm, instanceTCPConnectionPeer)},
      {build(vm, "tcpConnectionClose"), build(vm, instanceTCPConnectionClose)},
      {build(vm, "udpSocketCreate"), build(vm, instanceUDPSocketCreate)},
      {build(vm, "udpSocketBind"), build(vm, instanceUDPSocketBind)},
      {build(vm, "udpSocketPort"), build(vm, instanceUDPSocketPort)},
      {build(vm, "udpSocketSendTo"), build(vm, instanceUDPSocketSendTo)},
      {build(vm, "udpSocketReceiveFrom"), build(vm, instanceUDPSocketReceiveFrom)},
      {build(vm, "udpSocketClose"), build(vm, instanceUDPSocketClose)},
      {build(vm, "exec"), build(vm, instanceExec)},
      {build(vm, "pipe"), build(vm, instancePipe)},
      {build(vm, "pipeConnectionRead"), build(vm, instancePipeConnectionRead)},
      {build(vm, "pipeConnectionWrite"), build(vm, instancePipeConnectionWrite)},
      {build(vm, "pipeConnectionShutdown"), build(vm, instancePipeConnectionShutdown)},
      {build(vm, "pipeConnectionClose"), build(vm, instancePipeConnectionClose)},
      {build(vm, "getPID"), build(vm, instanceGetPID)},
      {build(vm, "getHostByName"), build(vm, instanceGetHostByName)},
      {build(vm, "uName"), build(vm, instanceUName)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::boostenv::builtins::ModOS::BootURLLoad instanceBootURLLoad;
  mozart::boostenv::builtins::ModOS::Rand instanceRand;
  mozart::boostenv::builtins::ModOS::Srand instanceSrand;
  mozart::boostenv::builtins::ModOS::RandLimits instanceRandLimits;
  mozart::boostenv::builtins::ModOS::GetEnv instanceGetEnv;
  mozart::boostenv::builtins::ModOS::PutEnv instancePutEnv;
  mozart::boostenv::builtins::ModOS::GetDir instanceGetDir;
  mozart::boostenv::builtins::ModOS::GetCWD instanceGetCWD;
  mozart::boostenv::builtins::ModOS::ChDir instanceChDir;
  mozart::boostenv::builtins::ModOS::Tmpnam instanceTmpnam;
  mozart::boostenv::builtins::ModOS::Fopen instanceFopen;
  mozart::boostenv::builtins::ModOS::Fread instanceFread;
  mozart::boostenv::builtins::ModOS::Fwrite instanceFwrite;
  mozart::boostenv::builtins::ModOS::Fseek instanceFseek;
  mozart::boostenv::builtins::ModOS::Fclose instanceFclose;
  mozart::boostenv::builtins::ModOS::Stdin instanceStdin;
  mozart::boostenv::builtins::ModOS::Stdout instanceStdout;
  mozart::boostenv::builtins::ModOS::Stderr instanceStderr;
  mozart::boostenv::builtins::ModOS::System instanceSystem;
  mozart::boostenv::builtins::ModOS::TCPAcceptorCreate instanceTCPAcceptorCreate;
  mozart::boostenv::builtins::ModOS::TCPAcceptorPort instanceTCPAcceptorPort;
  mozart::boostenv::builtins::ModOS::TCPAccept instanceTCPAccept;
  mozart::boostenv::builtins::ModOS::TCPCancelAccept instanceTCPCancelAccept;
  mozart::boostenv::builtins::ModOS::TCPAcceptorClose instanceTCPAcceptorClose;
  mozart::boostenv::builtins::ModOS::TCPConnect instanceTCPConnect;
  mozart::boostenv::builtins::ModOS::TCPConnectionRead instanceTCPConnectionRead;
  mozart::boostenv::builtins::ModOS::TCPConnectionWrite instanceTCPConnectionWrite;
  mozart::boostenv::builtins::ModOS::TCPConnectionShutdown instanceTCPConnectionShutdown;
  mozart::boostenv::builtins::ModOS::TCPConnectionPeer instanceTCPConnectionPeer;
  mozart::boostenv::builtins::ModOS::TCPConnectionClose instanceTCPConnectionClose;
  mozart::boostenv::builtins::ModOS::UDPSocketCreate instanceUDPSocketCreate;
  mozart::boostenv::builtins::ModOS::UDPSocketBind instanceUDPSocketBind;
  mozart::boostenv::builtins::ModOS::UDPSocketPort instanceUDPSocketPort;
  mozart::boostenv::builtins::ModOS::UDPSocketSendTo instanceUDPSocketSendTo;
  mozart::boostenv::builtins::ModOS::UDPSocketReceiveFrom instanceUDPSocketReceiveFrom;
  mozart::boostenv::builtins::ModOS::UDPSocketClose instanceUDPSocketClose;
  mozart::boostenv::builtins::ModOS::Exec instanceExec;
  mozart::boostenv::builtins::ModOS::Pipe instancePipe;
  mozart::boostenv::builtins::ModOS::PipeConnectionRead instancePipeConnectionRead;
  mozart::boostenv::builtins::ModOS::PipeConnectionWrite instancePipeConnectionWrite;
  mozart::boostenv::builtins::ModOS::PipeConnectionShutdown instancePipeConnectionShutdown;
  mozart::boostenv::builtins::ModOS::PipeConnectionClose instancePipeConnectionClose;
  mozart::boostenv::builtins::ModOS::GetPID instanceGetPID;
  mozart::boostenv::builtins::ModOS::GetHostByName instanceGetHostByName;
  mozart::boostenv::builtins::ModOS::UName instanceUName;
};
void registerBuiltinModOS(VM vm) {
  auto module = std::make_shared<ModOS>(vm);
  vm->registerBuiltinModule(module);
}

}

namespace biref {
using namespace ::mozart;

class ModVM: public BuiltinModule {
public:
  ModVM(VM vm): BuiltinModule(vm, "VM") {
    instanceNcores.setModuleName("VM");
    instanceCurrent.setModuleName("VM");
    instanceNew.setModuleName("VM");
    instanceGetPort.setModuleName("VM");
    instanceIdentForPort.setModuleName("VM");
    instanceGetStream.setModuleName("VM");
    instanceCloseStream.setModuleName("VM");
    instanceList.setModuleName("VM");
    instanceKill.setModuleName("VM");
    instanceMonitor.setModuleName("VM");

    UnstableField fields[] = {
      {build(vm, "ncores"), build(vm, instanceNcores)},
      {build(vm, "current"), build(vm, instanceCurrent)},
      {build(vm, "new"), build(vm, instanceNew)},
      {build(vm, "getPort"), build(vm, instanceGetPort)},
      {build(vm, "identForPort"), build(vm, instanceIdentForPort)},
      {build(vm, "getStream"), build(vm, instanceGetStream)},
      {build(vm, "closeStream"), build(vm, instanceCloseStream)},
      {build(vm, "list"), build(vm, instanceList)},
      {build(vm, "kill"), build(vm, instanceKill)},
      {build(vm, "monitor"), build(vm, instanceMonitor)},
    };
    UnstableNode label = build(vm, "export");
    UnstableNode module = buildRecordDynamic(
      vm, label, std::extent<decltype(fields)>::value, fields);
    initModule(vm, std::move(module));
  }
private:
  mozart::boostenv::builtins::ModVM::Ncores instanceNcores;
  mozart::boostenv::builtins::ModVM::Current instanceCurrent;
  mozart::boostenv::builtins::ModVM::New instanceNew;
  mozart::boostenv::builtins::ModVM::GetPort instanceGetPort;
  mozart::boostenv::builtins::ModVM::IdentForPort instanceIdentForPort;
  mozart::boostenv::builtins::ModVM::GetStream instanceGetStream;
  mozart::boostenv::builtins::ModVM::CloseStream instanceCloseStream;
  mozart::boostenv::builtins::ModVM::List instanceList;
  mozart::boostenv::builtins::ModVM::Kill instanceKill;
  mozart::boostenv::builtins::ModVM::Monitor instanceMonitor;
};
void registerBuiltinModVM(VM vm) {
  auto module = std::make_shared<ModVM>(vm);
  vm->registerBuiltinModule(module);
}

}
