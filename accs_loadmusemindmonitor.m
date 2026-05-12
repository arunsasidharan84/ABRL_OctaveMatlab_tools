function EEG = accs_loadmusemindmonitor(filename,srate)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% accs_loadmusemindmonitor
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

M = importdata(filename, ',');

%% Get header
headerNames =  M.textdata(1,:);
if length(headerNames) == 1, headerNames = strsplit(headerNames{1}, ','); end
if sum(cellfun(@(x) isempty(x),headerNames))>1, headerNames = strsplit(headerNames{1}, ','); end

%% Get data
EEGdata     = M.data';
eventlist   = M.textdata(3:end,1);

if size(EEGdata,1) < length(headerNames)-2
    % Read using readtable
    opts = delimitedTextImportOptions("NumVariables", length(headerNames));
    opts.DataLines = [2, Inf];
    opts.Delimiter = ",";
    opts.VariableNames = headerNames;
    opts.VariableTypes = ["string",repmat("double",[1,length(headerNames)-2]),"string"];
    opts.ExtraColumnsRule = "ignore";
    opts.EmptyLineRule = "read";
    opts.ConsecutiveDelimitersRule = "split";
    opts = setvaropts(opts, headerNames(2:end-1), "EmptyFieldRule", "auto");
    %opts = setvaropts(opts, "TimeStamp", "InputFormat", "yyyy-MM-dd");
    x = readtable(filename, opts);
    
    %EEGdata = table2array(x(~contains(x.Elements,{'/muse/elements','Marker','/muse/event'}),2:end-1))';
    EEGdata = table2array(x(:,2:end-1))';
    eventlist = cellstr(x.Elements);
end

% fist column (time stamp is not imported as 0)
if size(EEGdata,1) < length(headerNames)-1, headerNames(1)   = []; end
if size(EEGdata,1) < length(headerNames)  , headerNames(end) = []; end

%% Figuring out optimal sampling rate from unique time stamps
if isempty(srate)
    fprintf('Figuring out optimal sampling rate...\n');
    try
        rng('default');
        uniqueTime = unique(M.textdata(2:end,1));
        shuffleInd = shuffle([1:length(uniqueTime)]);
        timeTmp    = uniqueTime(shuffleInd(1:20));
        [pointInd,unShuffleInd] = sort(shuffleInd(1:20));
        timeTmp    = timeTmp(unShuffleInd);
        timeNum    = datenum(timeTmp)*24*3600;
        [~, ~, ~, slope, ~] = fastregress(pointInd, timeNum, 0);
        srate = 1/slope;
    catch
        disp('Error while calculating sampling rate, using default 300 Hz');
        srate = 256;
    end
    fprintf('Sampling rate: %2.2f Hz\n', srate);
else
    srate = 256;
end

%% Process data
skiprows    = find(sum(isnan(EEGdata),1)==size(EEGdata,1));
EEGdata(:,skiprows) = [];

npnts       = size(EEGdata,2) ;
eegtimes    = 0:1/srate:(npnts-1)/srate;
chanlist    = headerNames;

%% Get markers
eventlist(skiprows(skiprows>1)-1) = [];
eventindx   = find(contains(eventlist,'Marker'));
eventlist   = eventlist(eventindx);
eventtimes  = eegtimes(eventindx)';

%% Put it into EEGLAB structure
annotation.event        = eventlist;
annotation.starttime    = eventtimes;
annotation.duration     = ones(size(eventtimes));
EEG = accs_createEEGLABformat(EEGdata,srate,chanlist,annotation);


