% Runs accs_sleep_StageAnalyser on every hypnogram in hypnograms.txt and
% writes all outputs to matlab_results.txt (for the CCS Sleep Studio parity check).
here = fileparts(mfilename('fullpath'));
addpath(fileparts(here));
fprintf('accs_SplitVec: %s\nmintersect: %s\n', which('accs_SplitVec'), which('mintersect'));
lines = strsplit(fileread(fullfile(here,'hypnograms.txt')), newline);
fid = fopen(fullfile(here,'matlab_results.txt'),'w');
fprintf(fid, 'SPLITVEC %s\nMINTERSECT %s\n', which('accs_SplitVec'), which('mintersect'));
for i = 1:numel(lines)
  ln = strtrim(lines{i}); if isempty(ln), continue; end
  sp = find(ln==' ',1); name = ln(1:sp-1);
  sd = struct(); sd.sleepStage_list = strsplit(ln(sp+1:end), ',')'; sd.subjectName = name;
  fprintf(fid, '### %s\n', name);
  try
    evalc('r = accs_sleep_StageAnalyser(sd, 0, 1);');
  catch err
    fprintf(fid, 'ERROR %s\n', err.message); continue
  end
  f = fieldnames(r.fullnight);
  for k=1:numel(f), fprintf(fid,'%s %.10g\n', f{k}, r.fullnight.(f{k})); end
  fprintf(fid,'starts'); fprintf(fid,' %d', r.SleepCycle_start); fprintf(fid,'\n');
  fprintf(fid,'ends'); fprintf(fid,' %d', r.SleepCycle_end); fprintf(fid,'\n');
  if isfield(r,'cycle')
    for c=1:numel(r.cycle)
      g = fieldnames(r.cycle(c));
      for k=1:numel(g)
        v = r.cycle(c).(g{k}); if isempty(v), continue; end
        fprintf(fid,'C%d_%s %.10g\n', c, g{k}, v);
      end
    end
  end
end
fclose(fid);
fprintf('DONE: %d hypnograms -> matlab_results.txt\n', numel(lines));
