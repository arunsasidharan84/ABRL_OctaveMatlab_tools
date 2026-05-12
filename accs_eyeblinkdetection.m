function evt = accs_eyeblinkdetection(data,srate)
    % Options structure
    OPTIONS    = struct('bandpass',     [1.5, 15], ...  % Filter the signal before performing the detection, [highpass, lowpass]
                        'threshold',    2, ...          % Create an event if the value goes > threshold * standard deviation
                        'blanking',     .8, ...         % No events can be detected during the blanking period
                        'maxcross',     10, ...         % Max number of bounces accepted in one blanking period (to ignore high-frequency oscillations)
                        'ampmin',       0, ...          % Minimum absolute value accepted for a detected peak
                        'isnoisecheck', 1, ...          % If 1, perform a noise quality check on the detected events
                        'noisethresh',  2.5, ...        %    => Noise threshold (x standard deviation or the rms)
                        'isclassify',   1, ...          % If 1, classify the events in different morphological categories
                        'corrval',      .8, ...         %    => Correlation threshold
                        'ismaxpeak',    1);             % If 1, the max point defines the event, else, first thresh crossing defines the event 
 
    % Convert blanking period to number of samples
    blankSmp = round(OPTIONS.blanking * srate);
    % Initialize output
    evt = {};
    % If blanking period longer than the signal to process: exit
    if (blankSmp >= length(data))
        warning('The blanking period between two events is longer than the signal. Cannot perform detection.');
    end
    
    % ===== FILTER RECORDINGS =====
    % Filter recordings
    [data, ~] = eegfilt(data, srate, OPTIONS.bandpass(1), OPTIONS.bandpass(2));
    smpTransient = 0;

    % Absolute value
    Fabs = abs(data);
    Fsig = data;
    Fmask = [];

    % Ignore the first and last 2% of the signal (in case of artifacts): Max of 2s
    nIgnore = size(Fsig,2) * 0.02 + smpTransient;
    nIgnore = round(min(2*srate, nIgnore));
    Fsig = Fsig(nIgnore:end-nIgnore+1);
    % Compute standard deviation
    stdF = std(Fsig);
    
    % ===== DETERMINE THRESHOLD =====
    % Theshold, in number of times the std
    threshVal = OPTIONS.threshold * stdF;
    % Find all the indices that are above the threshold
    iThresh = find(Fabs(1:end-blankSmp) > threshVal);
    % Nothing detected: exit
    if isempty(iThresh)
        return;
    end

    % ===== FIND EVENTS =====
    events = repmat(struct('index',[], 'rms',0), 0);
    i = 1;
    while ~isempty(i)
        % Get window
        iWindow = iThresh(i) + (0:blankSmp-1);
        % Find number of peaks
        iTh = find(Fabs(iWindow) > threshVal);
        diTh = diff(iTh);
        iPeak = find(diTh > 1);
        nPeaks = max(length(iPeak),1);
        if OPTIONS.ismaxpeak
            [FmaxWin, iMaxWin] = max(Fabs(iWindow));
        else %is first maximum after threshold crossing
            [FmaxWin, iMaxWin] = max(Fabs(iWindow(1:iPeak(1))));
        end
        % Event sample
        iMax = iThresh(i) + iMaxWin - 1;
        % If the peaks meet the criteria, this is an event
        if (nPeaks < OPTIONS.maxcross) && (Fabs(iMax) > OPTIONS.ampmin) && (isempty(Fmask) || (Fmask(iMax) == 1))
            iEvt = length(events) + 1;
            events(iEvt).rms   = sqrt(mean(Fabs(iWindow).^2));
            events(iEvt).index = iMax;
        end
        % Skip ahead past blank period
        i = find(iThresh > iMax + blankSmp, 1);
    end
    % Nothing detected: exit
    if isempty(events)
        return;
    end
    
    % ===== NOISE CHECKING =====
    if OPTIONS.isnoisecheck
        % Exclude events that do not meet noise criteria
        rms_mean = mean([events.rms]); % mean rms of all events
        rms_std = std([events.rms]); % std of rms for all events
        rms_thresh = rms_mean + (rms_std * OPTIONS.noisethresh); % rms threshold
        b = [events.rms] < rms_thresh; % find events less than rms threshold
        events = [events(b).index];
    else
        events = [events.index];
    end
    % Nothing detected: exit
    if isempty(events)
        return;
    end

    % ===== SORT BY MORPHOLOGY =====
    if OPTIONS.isclassify
        % Time window: [-200,200]ms
        iWindow = [round(-.2 .* srate), round(.2 .* srate)];
        % We need to remove all the events that are before or after this time window
        iRmEvt = find((events <= -iWindow(1)) | (events >= length(data) - iWindow(2)));
        if ~isempty(iRmEvt)
            events(iRmEvt) = [];
        end
        % No events left: exit
        if isempty(events)
            warning('The classification removed all the possible events.');
            return;
        end
        % Create first ref event type
        refEvt = data(events(1) + (iWindow(1):iWindow(2)));
        evtType = -1 * ones(size(events));
        evtCount = 1;
        % Loop through all events
        for i = 2:length(events)
            newEvt = data(events(i) + (iWindow(1):iWindow(2)));
            % Loop through all types
            for j = 1:size(refEvt,1)
                c = corrcoef(newEvt, refEvt(j,:));
                if (c(1,2) > OPTIONS.corrval)
                    evtType(i)  = j;
                    evtCount(j) = evtCount(j) + 1;
                    break;
                end
            end
            % If no match create a new type
            if (evtType(i) == -1)
                j = size(refEvt,1) + 1;
                refEvt(j,:) = newEvt;
                evtType(i)  = j;
                evtCount(j) = 1;
            end
        end
        % Keep only the bigger clusters
        if any(evtCount > 5)
            iOkType = find(evtCount > 5);
        else
            iOkType = 1:length(evtCount);
        end
        % Order by cluster size
        [tmp__, iSort] = sort(evtCount(iOkType), 'descend');
        iOkType = iOkType(iSort);

        % Create output cell array
        for i = 1:length(iOkType)
            evt{i} = events(evtType == iOkType(i));
        end
    else
        evt = events;
    end
end
