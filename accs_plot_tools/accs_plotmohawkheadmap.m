function accs_plotmohawkheadmap(chanconnections,chanlist,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% MOHAWK PLOT by Dr Chennu
% accs_plotmohawkheadmap
%       - To generate mohawk 3D headMap with connectivity arcs
% 
% Usage: accs_plotmohawkheadmap(chanconnections,chanlist)
%        accs_plotmohawkheadmap(chanconnections,chanlist,aheight,acriteria,athick,headcmap,arccmap)
% 
% Inputs:
%		channel_values 	= vector with channel values to plot
%       chanlist        = string array of channel list or chanloc structure
%
% Optional Inputs:
%		aheight		    = scaling for arc height
%                           [min max] between range based on strength
%                           [val] fixed  
%       acriteria       = colouring criteria of arcs
%                           'module' (Default)
%                           'strength'
%       athick          = thickness for arcs
%                           [min max] between range based on strength
%                           [val] fixed 
%       headcmap        = head colourmap
%                           'winter' (Default)
%       arccmap         = arc colourmap
%                           'winter' (Default)
%       plotinter       = plot intermodule arcs
%                           'on' (Default)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

if iscellstr(chanlist)
    eeg_chanloc    = accs_generateChanlocs(chanlist);
elseif isstruct(chanlist)
    eeg_chanloc = chanlist;
end
nchans = length(eeg_chanloc);
if ~exist('splinefile.spl','file')
    mohawk_headplot('setup', eeg_chanloc, 'splinefile.spl')
end
title('MOHAWK plot')

if length(varargin) >= 1
    if ~isempty(varargin{1})
	    param.aheight  = varargin{1};
    end
else
    param.aheight  = 8.25;
end

if length(varargin) >= 2
    if ~isempty(varargin{2})
	    param.acriteria  = varargin{2};
    end
else
    param.acriteria  = 'module';%'module' / 'strength'
end

if length(varargin) >= 3
    if ~isempty(varargin{3})
	    param.athick  = varargin{3};
    end
else
    param.athick  = 1.1;
end

if length(varargin) >= 4
    if ~isempty(varargin{4})
	    param.headcmap  = varargin{4};
    end
else
    param.headcmap  = 'winter';
end

if length(varargin) >= 5
    if ~isempty(varargin{5})
	    param.arccmap  = varargin{5};
    end
else
    param.arccmap  = 'winter';
end

if length(varargin) >= 6
    if ~isempty(varargin{6})
	    param.plotinter  = varargin{6};
    end
else
    param.plotinter  = 'on';    
end

% Convert to square matrix
E = [chanconnections.chanPairs,chanconnections.connectStrength];
C = zeros(nchans);
C(sub2ind(size(C),E(:,2),E(:,1))) = E(:,3);
C(sub2ind(size(C),E(:,1),E(:,2))) = E(:,3);
C(logical(eye(size(C)))) = NaN;% Remove diagonal entries
    
matrix = C;
matrix(isnan(matrix)) = 0;

minfo = community_louvain(matrix);

values = nan(1,nchans);
for c = 1:size(matrix,1)
    values(c) = nansum(matrix(c,:))/(size(matrix,2)-1);
end
[~,chanlocs3d] = mohawk_headplot(values,'splinefile.spl');
splinefileinfo = load('splinefile.spl','-mat');
hold on

xlim('auto'); ylim('auto'); zlim('auto');

arccmap = colormap(param.arccmap);
colormap(param.headcmap);
cidx = round(matrix .* size(arccmap,1));
cidx(cidx <= 0) = 1;
cidx(cidx > size(arccmap,1)) = size(arccmap,1);


param.numcolors = max(minfo);

if isvector(param.aheight) && length(param.aheight) == 2
    if param.aheight(1) ~= param.aheight(2)
        archeight = rescale(matrix,param.aheight(1),param.aheight(2));
    else
        archeight = matrix*param.aheight(1);
    end
else
    archeight = ones(size(matrix))*param.aheight;
end

if isvector(param.athick) && length(param.athick) == 2
    if param.athick(1) ~= param.athick(2)
        arcthickness = rescale(matrix,param.athick(1),param.athick(2));
    else
        arcthickness = matrix*param.athick(1);
    end
else
    arcthickness = ones(size(matrix))*param.athick;
end

colorlist = arccmap(round(((1:param.numcolors)/param.numcolors)*size(arccmap,1)),:);
for r = splinefileinfo.indices % 1:size(matrix,1)
    for c = splinefileinfo.indices %    1:size(matrix,2)
        if r < c && matrix(r,c) > 0
            %eheight = (matrix(r,c)*param.aheight)+1;            
            if minfo(r) == minfo(c)
                if strcmp(param.acriteria,'strength')
                    ecol = arccmap(cidx(r,c),:);
                elseif strcmp(param.acriteria,'module')
                    ecol = colorlist(minfo(r),:);
                end
                plotarc3d(chanlocs3d([r,c],:),archeight(r,c),ecol,arcthickness(r,c));
            elseif strcmp(param.plotinter,'on')
                plotarc3d(chanlocs3d([r,c],:),archeight(r,c),[0 0 0],arcthickness(r,c));
            else
                if strcmp(param.acriteria,'strength')
                    ecol = arccmap(cidx(r,c),:);
                elseif strcmp(param.acriteria,'module')
                    ecol = colorlist(minfo(r),:);
                end
                plotarc3d(chanlocs3d([r,c],:),archeight(r,c),ecol,arcthickness(r,c));
            end
        end
    end
end

hold off