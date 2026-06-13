classdef marginalPlot < handle
% marginalPlot: Visualization of grouped data with main plot and marginal plots
%   Creates (scatter, contour, regression, etc.) main plot with upper (X-axis)
%   and right (Y-axis) marginal distributions (histogram, boxplot, violin, rug, etc.).
%   A total of 99 combinations are currently available.
% =========================================================================
% Basic usage
% -------------------------------------------------------------------------
%     % Generate three Gaussian-distributed datasets
%     Data1 = mvnrnd([ 2, 3], [1, 0;0, 2], 300);
%     Data2 = mvnrnd([ 6, 7], [1, 0;0, 2], 300);
%     Data3 = mvnrnd([14, 9], [1, 0;0, 1], 300);
%     DataSet  = {Data1, Data2, Data3};
% 
%     % Create marginal plot object and draw
%     MP = marginalPlot(DataSet, 'MainType',6, 'UpperType',5, 'RightType',10);
%     MP.draw();
% =========================================================================
% Zhaoxu Liu / slandarer (2026). marginal plot 
% (https://www.mathworks.com/matlabcentral/fileexchange/123470-marginal-plot), 
% MATLAB Central File Exchange. Retrieved April 28, 2026.

    properties
        arginList = {'SetName', 'CData', 'ClassName', 'MainType', 'UpperType', 'RightType'}

        fig = [] % Figure handle.
        axM      % Main axes.
        axU      % Upper axes.
        axR      % Right axes.

        MainType  = 1  % MainType : 1 - 9  
        % ===========================================================================
        %  No. | Type         | Description
        % -----|--------------|------------------------------------------------------
        %   1  | 'scatter'    | Scatter plot with filled markers
        %   2  | 'contour'    | Contour plot based on kernel density estimation
        %   3  | 'pred'       | Linear regression with prediction interval (polyfit)
        %   4  | 'convhull'   | Scatter plot with convex hull outline
        %   5  | 'cover'      | Scatter plot with buffered/expanded convex hull (rounded)
        %   6  | 'ellipse'    | Scatter plot with confidence ellipse (99%)
        %   7  | 'centroid'   | Star plot: points connected to group centroid
        %   8  | 'errorbar'   | Cross error bar (mean ± std) for each group
        %   9  | 'conf'       | Linear regression with confidence interval (fitlm)
        % ---------------------------------------------------------------------------

        UpperType = 1  % UpperType : 1 - 11   
        RightType = 1  % RightType : 1 - 11         
        % ===========================================================================
        %  No. | Type           | Description
        % -----|----------------|----------------------------------------------------
        %   1  | 'hist'         | Standard histogram
        %   2  | 'kd-area'      | Kernel density estimation area (filled)
        %   3  | 'kd-line'      | Kernel density estimation line only
        %   4  | 'kd-both'      | Kernel density area + line
        %   5  | 'kd-hist'      | Histogram overlayed with kernel density line
        %   6  | 'box'          | Box plot (median, quartiles, outliers)
        %   7  | 'violin'       | Full violin plot (symmetric KDE)
        %   8  | 'rug'          | Rug plot (vertical/horizontal line scatter)
        %   9  | 'joyplot'      | Joyplot / Ridgeline plot (stacked KDE)
        %  10  | 'half-violin'  | Half violin plot (right side only, compact)
        %  11  | 'raincloud'    | Raincloud plot (half-violin + scatter)
        % ---------------------------------------------------------------------------


        DataSet  % DataSet = {Data1, Data2, ... ...}, Data = [x1, y2; x2, y2;... ...] 
        ClassNum
        ClassName

        CData = [102,173,194;  36, 59, 66; 232, 69, 69; 194,148,102;  54, 43, 33]./255;
        % Alternative color schemes :
        % CData = [211, 43, 43;  61, 96,137; 249,206, 61;  76,103, 86;  80, 80, 80]./255;
        % CData = [223,122, 94;  60, 64, 91; 130,178,154; 244,241,222; 240,201,134]./255;
        % CData = [122,117,119; 255,163, 25; 135,146, 73; 126, 15,  4;  30, 93,134]./255;
        % CData = [198,199,201;  38, 74, 96; 209, 80, 51; 241,174, 44;  12, 13, 15]./255;
        % CData = [235, 75, 55;  77,186,216;  58, 84,141;   2,162,136; 245,155,122]./255;
        % CData = [ 23, 23, 23; 121, 17, 36;  31, 80, 91;  44,  9, 75;  61, 36, 42]./255;
        % CData = [ 47, 62, 66; 203,129, 70;   0, 64,115; 152, 58, 58;  20, 72, 83]./255;

        lgdHdl; pltHdl
        XLen = [inf, -inf];
        YLen = [inf, -inf];
    end

    methods
        function obj = marginalPlot(varargin)
            if isa(varargin{1}, 'matlab.ui.Figure')
                obj.fig = varargin{1}; varargin(1) = [];
            end

            obj.DataSet = varargin{1};
            varargin(1) = [];

            % Parse name-value input arguments.
            for i = 1:2:(length(varargin) - 1)
                tIndex = ismember(lower(obj.arginList), lower(varargin{i}));
                if any(tIndex)
                    obj.(obj.arginList{tIndex}) = varargin{i + 1};
                end
            end

            obj.ClassNum = length(obj.DataSet);
            if isempty(obj.ClassName) || (length(obj.ClassName) < obj.ClassNum)
                obj.ClassName = compose('Class-%d', 1:obj.ClassNum);
            end

            if size(obj.CData, 1) < obj.ClassNum
                obj.CData = [obj.CData; .3 + .6.*rand([obj.ClassNum, 3])];
            end

            for i = 1:length(obj.DataSet)
                tX = obj.DataSet{i}(:, 1);
                tY = obj.DataSet{i}(:, 2);
                obj.XLen(1) = min(obj.XLen(1), min(tX));
                obj.XLen(2) = max(obj.XLen(2), max(tX));
                obj.YLen(1) = min(obj.YLen(1), min(tY));
                obj.YLen(2) = max(obj.YLen(2), max(tY));
            end
        end

        function obj = draw(obj)
            if isempty(obj.fig)
                obj.fig = figure('Units','normalized','Position',[.3,.2,.5,.63]);
            end
            % -------------------------------------------------------------------------
            % Create the main axes and perform basic decoration.
            obj.axM = axes('Parent',obj.fig, 'NextPlot','add', 'Position',[.08,.08,.65,.65], 'LineWidth',1.1, ...
                'Box','on', 'TickDir','in', 'XMinorTick','on', 'YMinorTick','on', 'XGrid','on', 'YGrid','on', ...
                'GridLineStyle','--', 'FontName','Times New Roman', 'FontSize',12, 'GridAlpha',.09);
            obj.axM.XLabel.String = 'Main XXXXX';
            obj.axM.YLabel.String = 'Main YYYYY';
            obj.axM.XLabel.FontSize = 14;
            obj.axM.YLabel.FontSize = 14;
            % -------------------------------------------------------------------------
            % Create the right axes and perform basic decoration.
            obj.axR = axes('Parent',obj.fig, 'NextPlot','add', 'Position',[.75,.08,.23,.65], 'LineWidth',1.1, ...
                'Box','off', 'TickDir','out', 'XMinorTick','on', 'YMinorTick','on', 'XGrid','on', 'YGrid','on', ...
                'GridLineStyle','--', 'FontName','Times New Roman', 'FontSize',12, 'GridAlpha',.09, ...
                'TickLength',[.006 .015], 'YTickLabel','');
            obj.axR.XLabel.String = 'Y-axis data statistics';
            obj.axR.XLabel.FontSize = 14;
            % -------------------------------------------------------------------------
            % Create the upper axes and perform basic decoration.
            obj.axU = axes('Parent',obj.fig, 'NextPlot','add', 'Position',[.08,.76,.65,.2], 'LineWidth',1.1, ...
                'Box','off', 'TickDir','out', 'XMinorTick','on', 'YMinorTick','on', 'XGrid','on', 'YGrid','on', ...
                'GridLineStyle','--', 'FontName','Times New Roman', 'FontSize',12, 'GridAlpha',.09, ...
                'TickLength',[.006 .015], 'XTickLabel','');
            obj.axU.YLabel.String = 'X-axis data statistics';
            obj.axU.YLabel.FontSize = 14;

            % ==========================================================================
            % Diaplay data on main axes.
            switch obj.MainType
                case {'sactter', 1}
                    for i = 1:obj.ClassNum
                        scatter(obj.axM, obj.DataSet{i}(:, 1), obj.DataSet{i}(:, 2), 70, 'filled', ...
                            'CData',obj.CData(i, :), 'MarkerFaceAlpha',.6);       
                    end
                    obj.lgdHdl = legend(obj.axM, obj.ClassName, 'FontSize',14, 'Box','off', 'Location','best');
                case {'contour', 2}
                    for i = 1:obj.ClassNum
                        gridx1 = linspace(min(obj.DataSet{i}(:, 1)), max(obj.DataSet{i}(:, 1)), round(sqrt(size(obj.DataSet{i}, 1))));
                        gridx2 = linspace(min(obj.DataSet{i}(:, 2)), max(obj.DataSet{i}(:, 2)), round(sqrt(size(obj.DataSet{i}, 1))));
                        [x1, x2] = meshgrid(gridx1, gridx2); [m, n] = size(x1); x1 = x1(:); x2 = x2(:); 
                        xi = [x1, x2]; h = ksdensity(obj.DataSet{i}, xi);
                        contour(obj.axM, reshape(x1, [m, n]),reshape(x2, [m, n]), reshape(h, [m, n]),...
                            'LineWidth',1.2, 'EdgeColor',obj.CData(i,:));
                    end
                    obj.lgdHdl = legend(obj.axM, obj.ClassName, 'FontSize',14, 'Box','off', 'Location','best');
                case {'pred',3}
                    for i = 1:obj.ClassNum
                        [p, S] = polyfit(obj.DataSet{i}(:,1), obj.DataSet{i}(:,2), 1); 
                        x_fit = linspace(min(obj.DataSet{i}(:,1)), max(obj.DataSet{i}(:,1)), 100);
                        [y_fit, delta] = polyval(p, x_fit, S);
                        uy = y_fit + 2.*delta;
                        dy = y_fit - 2.*delta;
                        obj.pltHdl(i) = scatter(obj.axM, obj.DataSet{i}(:,1), obj.DataSet{i}(:,2), 30, 'filled', ...
                            'CData',obj.CData(i,:),'MarkerFaceAlpha',.6);
                        plot(obj.axM, x_fit, y_fit, 'Color',obj.CData(i,:), 'LineWidth',2.5)
                        fill(obj.axM, [x_fit, x_fit(end:-1:1)], [uy, dy(end:-1:1)], obj.CData(i,:), 'EdgeColor','none', 'FaceAlpha',.15)
                    end
                    obj.lgdHdl = legend(obj.axM, obj.pltHdl, obj.ClassName, 'FontSize',14, 'Box','off', 'Location','best');
                case {'convhull', 4}
                    for i = 1:obj.ClassNum
                        [ind, ~]=convhull(obj.DataSet{i});
                        obj.pltHdl(i)=scatter(obj.axM, obj.DataSet{i}(:,1), obj.DataSet{i}(:,2), 30, 'filled', ...
                            'CData',obj.CData(i,:), 'MarkerFaceAlpha',.9);
                        fill(obj.axM, obj.DataSet{i}(ind,1), obj.DataSet{i}(ind,2), obj.CData(i,:), 'FaceAlpha',.3, 'EdgeColor',obj.CData(i,:), 'LineWidth',2)
                    end
                    obj.lgdHdl = legend(obj.axM, obj.pltHdl, obj.ClassName, 'FontSize',14, 'Box','off', 'Location','best');
                case {'cover', 5}
                    for i = 1:obj.ClassNum
                        obj.pltHdl(i)=scatter(obj.axM, obj.DataSet{i}(:,1), obj.DataSet{i}(:,2), 30, 'filled', ...
                            'CData',obj.CData(i,:), 'MarkerFaceAlpha',.9);
                        R = max(max(obj.DataSet{i}(:,1)) - min(obj.DataSet{i}(:,1)), max(obj.DataSet{i}(:,2)) - min(obj.DataSet{i}(:,2)))./round(sqrt(size(obj.DataSet{i}, 1)));
                        tt = linspace(0,2*pi,100);
                        [ind,~] = convhull(obj.DataSet{i});
                        kPntSet = obj.DataSet{i}(ind,:);
                        kX = repmat(kPntSet(:,1), [1, 100]) + repmat(cos(tt).*R, [length(ind), 1]);
                        kY = repmat(kPntSet(:,2), [1, 100]) + repmat(sin(tt).*R, [length(ind), 1]);
                        kX = kX(:); kY = kY(:);
                        [ind, ~] = convhull([kX, kY]);
                        fill(obj.axM, kX(ind), kY(ind), obj.CData(i,:), 'FaceAlpha',0.3, 'EdgeColor',obj.CData(i,:), 'LineWidth',2)
                    end
                    obj.lgdHdl = legend(obj.axM, obj.pltHdl, obj.ClassName, 'FontSize',14, 'Box','off', 'Location','best');
                case {'ellipse', 6}
                    for i = 1:obj.ClassNum
                        obj.pltHdl(i)=scatter(obj.axM, obj.DataSet{i}(:,1), obj.DataSet{i}(:,2), 30, 'filled', ...
                            'CData',obj.CData(i,:), 'MarkerFaceAlpha',.9);
                        Mu = mean(obj.DataSet{i});
                        Y = obj.DataSet{i} - repmat(Mu, size(obj.DataSet{i},1), 1);
                        Sigma = cov(Y);% Sigma=(Y'*(ones(size(pntSet,1),1).*Y))./(size(pntSet,1)-1);
                        [X, Y] = getEllipse(Mu, Sigma, 9.21, 100);
                        fill(obj.axM, X, Y, obj.CData(i,:), 'FaceAlpha',0.3, 'EdgeColor',obj.CData(i,:), 'LineWidth',2)
                    end
                    obj.lgdHdl = legend(obj.axM, obj.pltHdl, obj.ClassName, 'FontSize',14, 'Box','off', 'Location','best');
                case {'centroid', 7}
                    for i = 1:obj.ClassNum
                        obj.pltHdl(i)=scatter(obj.axM, obj.DataSet{i}(:,1), obj.DataSet{i}(:,2), 30, 'filled', ...
                            'CData',obj.CData(i,:), 'MarkerFaceAlpha',.9);
                        Mu = mean(obj.DataSet{i});
                        LX = [obj.DataSet{i}(:,1), Mu(1).*ones(size(obj.DataSet{i}, 1), 1), nan(size(obj.DataSet{i}, 1), 1)].';
                        LY = [obj.DataSet{i}(:,2), Mu(2).*ones(size(obj.DataSet{i}, 1), 1), nan(size(obj.DataSet{i}, 1), 1)].';
                        plot(obj.axM, LX(:), LY(:), 'Color',[obj.CData(i,:),.4], 'LineWidth',1.2);
                    end
                    obj.lgdHdl = legend(obj.axM, obj.pltHdl, obj.ClassName, 'FontSize',14, 'Box','off', 'Location','best');
                case {'errorbar', 8}
                    for i = 1:obj.ClassNum
                        Mu = mean(obj.DataSet{i});
                        SX = std(obj.DataSet{i}(:,1));
                        SY = std(obj.DataSet{i}(:,2));
                        errorbar(obj.axM, Mu(1), Mu(2), SY, SY, SX, SX, 'o', 'LineWidth',1.5, 'Color',obj.CData(i,:), 'MarkerSize',10);
                    end
                    obj.lgdHdl = legend(obj.axM, obj.ClassName, 'FontSize',14, 'Box','off', 'Location','best');
                case {'conf',9}
                    for i = 1:obj.ClassNum
                        mdl = fitlm(obj.DataSet{i}(:,1), obj.DataSet{i}(:,2));
                        x_fit = linspace(min(obj.DataSet{i}(:,1)), max(obj.DataSet{i}(:,1)), 100).';
                        [y_fit, ci] = predict(mdl, x_fit, 'Alpha',.05);
                        obj.pltHdl(i) = scatter(obj.axM, obj.DataSet{i}(:,1), obj.DataSet{i}(:,2), 30, 'filled', ...
                            'CData',obj.CData(i,:),'MarkerFaceAlpha',.6);
                        plot(obj.axM, x_fit, y_fit, 'Color',obj.CData(i,:), 'LineWidth',2.5)
                        fill(obj.axM, [x_fit; flipud(x_fit)], [ci(:,2); flipud(ci(:,1))], obj.CData(i,:), 'EdgeColor','none', 'FaceAlpha',.15);
                    end
                    obj.lgdHdl = legend(obj.axM, obj.pltHdl, obj.ClassName, 'FontSize',14, 'Box','off', 'Location','best');
            end
            


            % ==========================================================================
            % Diaplay data on upper axes (Draw marginal plot).
            for i = 1:obj.ClassNum
            switch obj.UpperType
                case {'hist', 1}
                    histogram(obj.axU, obj.DataSet{i}(:,1),'FaceColor',obj.CData(i,:),...
                        'EdgeColor',[1 1 1]*.1, 'FaceAlpha',0.6, 'LineWidth',.8)
                case {'kd-area', 2}
                    [f,xi] = ksdensity(obj.DataSet{i}(:,1));
                    fill(obj.axU, [xi, xi(1)], [f, 0], obj.CData(i,:),...
                        'FaceAlpha',0.3, 'EdgeColor','none')
                case {'kd-line', 3}
                    [f, xi] = ksdensity(obj.DataSet{i}(:,1));
                    plot(obj.axU, xi, f, 'Color',obj.CData(i,:), 'LineWidth',2)
                case {'kd-both', 4}
                    [f, xi] = ksdensity(obj.DataSet{i}(:,1));
                    fill(obj.axU, [xi, xi(1)], [f, 0], obj.CData(i,:),...
                        'FaceAlpha',0.3, 'EdgeColor','none')
                    plot(obj.axU, xi, f, 'Color',obj.CData(i,:), 'LineWidth',2)
                case {'kd-hist', 5}
                    HU = histogram(obj.axU, obj.DataSet{i}(:,1),'FaceColor',obj.CData(i,:),...
                        'EdgeColor',[1 1 1]*.1, 'FaceAlpha',0.6, 'LineWidth',.8);
                    [f, xi] = ksdensity(obj.DataSet{i}(:,1));
                    plot(obj.axU, xi, f.*size(obj.DataSet{i}, 1).*HU.BinWidth, 'Color',obj.CData(i,:), 'LineWidth',2)
                case {'box', 6}
                    tjDataX = obj.DataSet{i}(:, 1); fullDataX = tjDataX;
                    outliBool = isoutlier(tjDataX, 'quartiles');
                    outli = tjDataX(outliBool);
                    scatter(obj.axU, outli, repmat(i, [sum(outliBool), 1]), 45, 'filled', ...
                        'CData',obj.CData(i,:), 'LineWidth',1.2, 'MarkerFaceAlpha',0.8)
                    tjDataX(outliBool) = [];
                    qt25 = quantile(fullDataX, 0.25);
                    qt75 = quantile(fullDataX, 0.75);
                    med = median(fullDataX);
                    plot(obj.axU, [max(tjDataX), qt75], [i, i], 'LineWidth',1.2, 'Color',[0,0,0])
                    plot(obj.axU, [min(tjDataX), qt25], [i, i], 'LineWidth',1.2, 'Color',[0,0,0])
                    plot(obj.axU, [max(tjDataX), max(tjDataX)], [-0.15, 0.15] + i, 'LineWidth',1.2, 'Color',[0,0,0])
                    plot(obj.axU, [min(tjDataX), min(tjDataX)], [-0.15, 0.15] + i, 'LineWidth',1.2, 'Color',[0,0,0])
                    plot(obj.axU, [med, med], [-0.25, 0.25] + i, 'LineWidth',1.2, 'Color',obj.CData(i,:))
                    fill(obj.axU, [qt25, qt25, qt75, qt75], i + 0.25 .* [-1, 1, 1, -1], obj.CData(i,:), ...
                        'FaceAlpha',0.3, 'EdgeColor',obj.CData(i,:), 'LineWidth',1.2);
                    obj.axU.YLim = [0, obj.ClassNum + 1];
                case {'violin', 7}   
                    tjDataX = obj.DataSet{i}(:, 1); fullDataX = tjDataX;
                    [f, xi] = ksdensity(tjDataX);
                    f(xi > max(tjDataX)) = []; xi(xi > max(tjDataX)) = [];
                    f(xi < min(tjDataX)) = []; xi(xi < min(tjDataX)) = [];
                    fill(obj.axU, [xi, xi(end:-1:1)], [f, -f(end:-1:1)].*diff(obj.XLen)./12 + i, obj.CData(i,:), ...
                        'FaceAlpha',0.3, 'EdgeColor',obj.CData(i,:), 'LineWidth',1.2);
                    outliBool = isoutlier(tjDataX, 'quartiles');
                    outli = tjDataX(outliBool);
                    scatter(obj.axU, outli, repmat(i, [sum(outliBool), 1]), 45, 'filled', ...
                        'CData',obj.CData(i,:), 'LineWidth',1.2, 'MarkerFaceAlpha',0.8)
                    tjDataX(outliBool) = [];
                    qt25 = quantile(fullDataX, 0.25);
                    qt75 = quantile(fullDataX, 0.75);
                    med = median(fullDataX);
                    plot(obj.axU, [max(tjDataX), qt75], [i, i], 'LineWidth',1.2, 'Color',[0,0,0])
                    plot(obj.axU, [min(tjDataX), qt25], [i, i], 'LineWidth',1.2, 'Color',[0,0,0])
                    fill(obj.axU, [qt25, qt25, qt75, qt75], i + 0.25 .* [-1, 1, 1, -1], [1,1,1], ...
                        'FaceAlpha',0.95, 'EdgeColor',obj.CData(i,:), 'LineWidth',1.2);
                    plot(obj.axU, [med, med], [-0.25, 0.25] + i, 'LineWidth',1.2, 'Color',obj.CData(i,:))
                    obj.axU.YLim = [0, obj.ClassNum + 1];
                case {'rug', 8}
                    LX = [obj.DataSet{i}(:,1), obj.DataSet{i}(:,1), obj.DataSet{i}(:,1).*nan]';
                    LY = repmat([i - .3, i + .3, nan], [size(obj.DataSet{i}, 1), 1])';
                    line(obj.axU, LX(:), LY(:), 'Color',[obj.CData(i,:), .4], 'lineWidth',1)
                    obj.axU.YLim = [0, obj.ClassNum + 1];
                case {'joyplot', 'ridgeline', 9}
                    [f,xi]=ksdensity(obj.DataSet{i}(:,1));
                    fill(obj.axU, [xi, xi(1)], [f, 0].*diff(obj.XLen)./12 + (i - 1).*.5,obj.CData(i,:),...
                        'FaceAlpha',0.3, 'EdgeColor','none');
                    plot(obj.axU, xi, f.*diff(obj.XLen)./12 + (i - 1).*.5, 'Color',obj.CData(i,:), 'LineWidth',1.2)
                case {'half-violin', 10}
                    tjDataX = obj.DataSet{i}(:, 1); fullDataX = tjDataX;
                    [f, xi] = ksdensity(tjDataX);
                    f(xi > max(tjDataX)) = []; xi(xi > max(tjDataX)) = [];
                    f(xi < min(tjDataX)) = []; xi(xi < min(tjDataX)) = [];
                    fill(obj.axU, [xi(1), xi, xi(end)], [0, f, 0].*diff(obj.XLen)./12 + i + 0.15, obj.CData(i,:), ...
                        'FaceAlpha',0.3, 'EdgeColor',obj.CData(i,:), 'LineWidth',1.2);
                    outliBool = isoutlier(tjDataX, 'quartiles');
                    outli = tjDataX(outliBool);
                    scatter(obj.axU, outli, repmat(i - 0.2, [sum(outliBool), 1]), 45, 'filled', ...
                        'CData',obj.CData(i,:), 'LineWidth',1.2, 'MarkerFaceAlpha',0.8)
                    tjDataX(outliBool) = [];
                    qt25 = quantile(fullDataX, 0.25);
                    qt75 = quantile(fullDataX, 0.75);
                    med = median(fullDataX);
                    plot(obj.axU, [max(tjDataX), qt75], [i, i] - 0.2, 'LineWidth',1.2, 'Color',[0,0,0])
                    plot(obj.axU, [min(tjDataX), qt25], [i, i] - 0.2, 'LineWidth',1.2, 'Color',[0,0,0])
                    fill(obj.axU, [qt25, qt25, qt75, qt75], i - 0.2 + 0.25 .* [-1, 1, 1, -1], [1,1,1], ...
                        'FaceAlpha',0.95, 'EdgeColor',obj.CData(i,:), 'LineWidth',1.2);
                    plot(obj.axU, [med, med], [-0.25, 0.25] + i - 0.2, 'LineWidth',1.2, 'Color',obj.CData(i,:))
                    obj.axU.YLim = [0, obj.ClassNum + 1];
                case {'raincloud', 11}
                    tjDataX = obj.DataSet{i}(:, 1); fullDataX = tjDataX;
                    [f, xi] = ksdensity(tjDataX);
                    f(xi > max(tjDataX)) = []; xi(xi > max(tjDataX)) = [];
                    f(xi < min(tjDataX)) = []; xi(xi < min(tjDataX)) = [];
                    fill(obj.axU, [xi(1), xi, xi(end)], [0, f, 0].*diff(obj.XLen)./12 + i + 0.15, obj.CData(i,:), ...
                        'FaceAlpha',0.3, 'EdgeColor',obj.CData(i,:), 'LineWidth',1.2);
                    scatter(obj.axU, obj.DataSet{i}(:, 1), obj.DataSet{i}(:, 1) .* 0 + i - 0.2 + 0.22 .* (rand(size(obj.DataSet{i}, 1), 1) - 0.5), ...
                        45, 'filled', 'CData',obj.CData(i,:), 'LineWidth',1.2, 'MarkerFaceAlpha',0.3)
                    outliBool = isoutlier(tjDataX, 'quartiles');
                    tjDataX(outliBool) = [];
                    qt25 = quantile(fullDataX, 0.25);
                    qt75 = quantile(fullDataX, 0.75);
                    med = median(fullDataX);
                    plot(obj.axU, [max(tjDataX), qt75], [i, i] - 0.2, 'LineWidth',1.2, 'Color',[0,0,0])
                    plot(obj.axU, [min(tjDataX), qt25], [i, i] - 0.2, 'LineWidth',1.2, 'Color',[0,0,0])
                    fill(obj.axU, [qt25, qt25, qt75, qt75], i - 0.2 + 0.25 .* [-1, 1, 1, -1], [1,1,1], ...
                        'FaceAlpha',0.95, 'EdgeColor',obj.CData(i,:), 'LineWidth',1.2);
                    plot(obj.axU, [med, med], [-0.25, 0.25] + i - 0.2, 'LineWidth',1.2, 'Color',obj.CData(i,:))
                    obj.axU.YLim = [0, obj.ClassNum + 1];
            end
            end

            % ==========================================================================
            % Diaplay data on right axes (Draw marginal plot).
            for i = 1:obj.ClassNum
            switch obj.RightType
                case {'hist', 1}
                    histogram(obj.axR, obj.DataSet{i}(:,2),'FaceColor', obj.CData(i,:), 'Orientation','horizontal',...
                        'EdgeColor',[1 1 1]*.1, 'FaceAlpha',0.6, 'LineWidth',.8)
                case {'kd-area', 2}
                    [f, yi] = ksdensity(obj.DataSet{i}(:,2));
                    fill(obj.axR, [f, 0], [yi, yi(1)], obj.CData(i,:),...
                        'FaceAlpha',0.3, 'EdgeColor','none')
                case {'kd-line', 3}
                    [f, yi] = ksdensity(obj.DataSet{i}(:,2));
                    plot(obj.axR, f, yi, 'Color',obj.CData(i,:), 'LineWidth',2)
                case {'kd-both', 4}
                    [f, yi] = ksdensity(obj.DataSet{i}(:,2));
                    fill(obj.axR, [f, 0], [yi, yi(1)], obj.CData(i,:),...
                        'FaceAlpha',0.3, 'EdgeColor','none')
                    plot(obj.axR, f, yi, 'Color',obj.CData(i,:), 'LineWidth',2)
                case {'kd-hist', 5}
                    HR = histogram(obj.axR, obj.DataSet{i}(:,2),'FaceColor', obj.CData(i,:), 'Orientation','horizontal',...
                        'EdgeColor',[1 1 1]*.1, 'FaceAlpha',0.6, 'LineWidth',.8);
                    [f, yi] = ksdensity(obj.DataSet{i}(:,2));
                    plot(obj.axR, f.*size(obj.DataSet{i}, 1).*HR.BinWidth, yi, 'Color',obj.CData(i,:), 'LineWidth',2)
                case {'box', 6}
                    tjDataY = obj.DataSet{i}(:, 2); fullDataY = tjDataY;
                    outliBool = isoutlier(tjDataY, 'quartiles');
                    outli = tjDataY(outliBool);
                    scatter(obj.axR, repmat(i, [sum(outliBool), 1]), outli, 45, 'filled', ...
                        'CData',obj.CData(i,:), 'LineWidth',1.2, 'MarkerFaceAlpha',0.8)
                    tjDataY(outliBool) = [];
                    qt25 = quantile(fullDataY, 0.25);
                    qt75 = quantile(fullDataY, 0.75);
                    med = median(fullDataY);
                    plot(obj.axR, [i, i], [max(tjDataY), qt75], 'LineWidth',1.2, 'Color',[0,0,0])
                    plot(obj.axR, [i, i], [min(tjDataY), qt25], 'LineWidth',1.2, 'Color',[0,0,0])
                    plot(obj.axR, [-0.15, 0.15] + i, [max(tjDataY), max(tjDataY)], 'LineWidth',1.2, 'Color',[0,0,0])
                    plot(obj.axR, [-0.15, 0.15] + i, [min(tjDataY), min(tjDataY)], 'LineWidth',1.2, 'Color',[0,0,0])
                    plot(obj.axR, [-0.25, 0.25] + i, [med, med], 'LineWidth',1.2, 'Color',obj.CData(i,:))
                    fill(obj.axR, i + 0.25 .* [-1, 1, 1, -1], [qt25, qt25, qt75, qt75], obj.CData(i,:), ...
                        'FaceAlpha',0.3, 'EdgeColor',obj.CData(i,:), 'LineWidth',1.2);
                    obj.axR.XLim = [0, obj.ClassNum + 1];
                case {'violin', 7}   
                    tjDataY = obj.DataSet{i}(:, 2); fullDataY = tjDataY;
                    [f, yi] = ksdensity(tjDataY);
                    f(yi > max(tjDataY)) = []; yi(yi > max(tjDataY)) = [];
                    f(yi < min(tjDataY)) = []; yi(yi < min(tjDataY)) = [];
                    fill(obj.axR, [f, -f(end:-1:1)].*diff(obj.YLen)./12 + i, [yi, yi(end:-1:1)], obj.CData(i,:), ...
                        'FaceAlpha',0.3, 'EdgeColor',obj.CData(i,:), 'LineWidth',1.2);
                    outliBool = isoutlier(tjDataY, 'quartiles');
                    outli = tjDataY(outliBool);
                    scatter(obj.axR, repmat(i, [sum(outliBool), 1]), outli, 45, 'filled', ...
                        'CData',obj.CData(i,:), 'LineWidth',1.2, 'MarkerFaceAlpha',0.8)
                    tjDataY(outliBool) = [];
                    qt25 = quantile(fullDataY, 0.25);
                    qt75 = quantile(fullDataY, 0.75);
                    med = median(fullDataY);
                    plot(obj.axR, [i, i], [max(tjDataY), qt75], 'LineWidth',1.2, 'Color',[0,0,0])
                    plot(obj.axR, [i, i], [min(tjDataY), qt25], 'LineWidth',1.2, 'Color',[0,0,0])
                    fill(obj.axR, i + 0.2 .* [-1, 1, 1, -1], [qt25, qt25, qt75, qt75], [1,1,1], ...
                        'FaceAlpha',0.95, 'EdgeColor',obj.CData(i,:), 'LineWidth',1.2);
                    plot(obj.axR, [-0.2, 0.2] + i, [med, med], 'LineWidth',1.2, 'Color',obj.CData(i,:))
                    obj.axR.XLim = [0, obj.ClassNum + 1];
                case {'rug', 8}
                    LY = [obj.DataSet{i}(:,2), obj.DataSet{i}(:,2), obj.DataSet{i}(:,2).*nan]';
                    LX = repmat([i - .3, i + .3, nan], [size(obj.DataSet{i}, 1), 1])';
                    line(obj.axR, LX(:), LY(:), 'Color',[obj.CData(i,:), .4], 'lineWidth',1)
                    obj.axR.XLim = [0, obj.ClassNum + 1];
                case {'joyplot', 'ridgeline', 9}
                    [f, yi] = ksdensity(obj.DataSet{i}(:,2));
                    fill(obj.axR, [f, 0].*diff(obj.YLen)./12 + (i - 1).*.5, [yi, yi(1)], obj.CData(i,:),...
                        'FaceAlpha',0.3, 'EdgeColor','none');
                    plot(obj.axR, f.*diff(obj.YLen)./12 + (i - 1).*.5, yi, 'Color',obj.CData(i,:), 'LineWidth',1.2)
                case {'half-violin', 10}
                    tjDataY = obj.DataSet{i}(:, 2); fullDataY = tjDataY;
                    [f, yi] = ksdensity(tjDataY);
                    f(yi > max(tjDataY)) = []; yi(yi > max(tjDataY)) = [];
                    f(yi < min(tjDataY)) = []; yi(yi < min(tjDataY)) = [];
                    fill(obj.axR, [0, f, 0].*diff(obj.YLen)./12 + i + 0.15, [yi(1), yi, yi(end)], obj.CData(i,:), ...
                        'FaceAlpha',0.3, 'EdgeColor',obj.CData(i,:), 'LineWidth',1.2);
                    outliBool = isoutlier(tjDataY, 'quartiles');
                    outli = tjDataY(outliBool);
                    scatter(obj.axR, repmat(i - 0.15, [sum(outliBool), 1]), outli, 45, 'filled', ...
                        'CData',obj.CData(i,:), 'LineWidth',1.2, 'MarkerFaceAlpha',0.8)
                    tjDataY(outliBool) = [];
                    qt25 = quantile(fullDataY, 0.25);
                    qt75 = quantile(fullDataY, 0.75);
                    med = median(fullDataY);
                    plot(obj.axR, [i, i] - 0.2, [max(tjDataY), qt75], 'LineWidth',1.2, 'Color',[0,0,0])
                    plot(obj.axR, [i, i] - 0.2, [min(tjDataY), qt25], 'LineWidth',1.2, 'Color',[0,0,0])
                    fill(obj.axR, i - 0.2 + 0.2 .* [-1, 1, 1, -1], [qt25, qt25, qt75, qt75], [1,1,1], ...
                        'FaceAlpha',0.95, 'EdgeColor',obj.CData(i,:), 'LineWidth',1.2);
                    plot(obj.axR, [-0.2, 0.2] + i - 0.2, [med, med], 'LineWidth',1.2, 'Color',obj.CData(i,:))
                    obj.axR.XLim = [0, obj.ClassNum + 1];
                case {'raincloud', 11}
                    tjDataY = obj.DataSet{i}(:, 2); fullDataY = tjDataY;
                    [f, yi] = ksdensity(tjDataY);
                    f(yi > max(tjDataY)) = []; yi(yi > max(tjDataY)) = [];
                    f(yi < min(tjDataY)) = []; yi(yi < min(tjDataY)) = [];
                    fill(obj.axR, [0, f, 0].*diff(obj.YLen)./12 + i + 0.15, [yi(1), yi, yi(end)], obj.CData(i,:), ...
                        'FaceAlpha',0.3, 'EdgeColor',obj.CData(i,:), 'LineWidth',1.2);
                    scatter(obj.axR, obj.DataSet{i}(:, 2) .* 0 + i - 0.2 + 0.22 .* (rand(size(obj.DataSet{i}, 1), 1) - 0.5) .* 2, ...
                        obj.DataSet{i}(:, 2), 45, 'filled', 'CData',obj.CData(i,:), 'LineWidth',1.2, 'MarkerFaceAlpha',0.3)
                    outliBool = isoutlier(tjDataY, 'quartiles');
                    tjDataY(outliBool) = [];
                    qt25 = quantile(fullDataY, 0.25);
                    qt75 = quantile(fullDataY, 0.75);
                    med = median(fullDataY);
                    plot(obj.axR, [i, i] - 0.2, [max(tjDataY), qt75], 'LineWidth',1.2, 'Color',[0,0,0])
                    plot(obj.axR, [i, i] - 0.2, [min(tjDataY), qt25], 'LineWidth',1.2, 'Color',[0,0,0])
                    fill(obj.axR, i - 0.2 + 0.2 .* [-1, 1, 1, -1], [qt25, qt25, qt75, qt75], [1,1,1], ...
                        'FaceAlpha',0.95, 'EdgeColor',obj.CData(i,:), 'LineWidth',1.2);
                    plot(obj.axR, [-0.2, 0.2] + i - 0.2, [med, med], 'LineWidth',1.2, 'Color',obj.CData(i,:))
                    obj.axR.XLim = [0, obj.ClassNum + 1];
            end
            end

            linkaxes([obj.axM, obj.axR], 'y')
            linkaxes([obj.axM, obj.axU], 'x')

            function [X, Y] = getEllipse(Mu, Sigma, S, pntNum)
                % 95%:5.991 | 99%:9.21 | 90%:4.605
                % (X - Mu)*inv(Sigma)*(X - Mu) = S

                invSig = inv(Sigma);

                [V, D] = eig(invSig);
                aa = sqrt(S/D(1));
                bb = sqrt(S/D(4));

                t = linspace(0, 2*pi, pntNum);
                XY = V*[aa*cos(t); bb*sin(t)];
                X = (XY(1,:) + Mu(1))';
                Y = (XY(2,:) + Mu(2))';
            end

        end
    end
end