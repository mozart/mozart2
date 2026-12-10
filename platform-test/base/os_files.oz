%%%
%%% Tests of OS.mkDir, OS.stat and OS.unlink.
%%%

functor
import
   OS
   Open
export
   Return
define
   %% Raises a system error: system(os(os Function Errno Message) ...)
   proc {ExpectSystemError P}
      try
         {P}
         raise noExceptionRaised end
      catch system(os(os _ _ _) ...) then skip
      end
   end

   proc {WithTmpDir P}
      Dir = {VirtualString.toAtom {OS.tmpnam}#'-os-files'}
   in
      {OS.mkDir Dir ['S_IRUSR' 'S_IWUSR' 'S_IXUSR']}
      try
         {P Dir}
      finally
         %% The OS module cannot remove directories.
         try {OS.system 'rm -rf '#Dir _} catch _ then skip end
      end
   end

   Return =
   os_files([
      mkDirAndStat(
         proc {$}
            {WithTmpDir
             proc {$ Dir}
                S = {OS.stat Dir}
             in
                S.type = dir
                {IsInt S.mtime} = true
                {IsInt S.size} = true
                {OS.mkDir Dir#'/sub' ['S_IRUSR' 'S_IWUSR' 'S_IXUSR']}
                {OS.stat Dir#'/sub'}.type = dir
             end}
         end
         keys:[os file])

      statRegularFile(
         proc {$}
            {WithTmpDir
             proc {$ Dir}
                F = {New Open.file
                     init(name:Dir#'/f.txt' flags:[write create truncate])}
                S
             in
                {F write(vs:"hello, world")}
                {F close}
                S = {OS.stat Dir#'/f.txt'}
                S.type = reg
                S.size = 12
                {IsInt S.mtime} = true
             end}
         end
         keys:[os file])

      unlinkRemovesFile(
         proc {$}
            {WithTmpDir
             proc {$ Dir}
                F = {New Open.file
                     init(name:Dir#'/f.txt' flags:[write create truncate])}
             in
                {F close}
                {OS.stat Dir#'/f.txt'}.type = reg
                {OS.unlink Dir#'/f.txt'}
                {ExpectSystemError proc {$} _ = {OS.stat Dir#'/f.txt'} end}
             end}
         end
         keys:[os file])

      missingPath(
         proc {$}
            {WithTmpDir
             proc {$ Dir}
                {ExpectSystemError proc {$} {OS.unlink Dir#'/nothing'} end}
                {ExpectSystemError proc {$} _ = {OS.stat Dir#'/nothing'} end}
             end}
         end
         keys:[os file])

      mkDirExisting(
         proc {$}
            {WithTmpDir
             proc {$ Dir}
                {ExpectSystemError
                 proc {$} {OS.mkDir Dir ['S_IRUSR' 'S_IWUSR' 'S_IXUSR']} end}
             end}
         end
         keys:[os file])
   ])
end
