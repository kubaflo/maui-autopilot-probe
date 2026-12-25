namespace Maui.Controls.Sample;

public partial class App : Application
{
	public App()
	{
		InitializeComponent();
	}

	protected override Window CreateWindow(IActivationState? activationState)
	{
		var labelOnly = Microsoft.Maui.ApplicationModel.Platform.CurrentActivity?.Intent
			?.GetBooleanExtra("label_only", false) == true;
		var page = new ContentPage
		{
			Title = labelOnly ? "Pager fallback" : "Button traversal"
		};
		if (labelOnly)
		{
			page.Content = new Label { Text = "This page has no focusable controls.", Margin = 24 };
			page.ToolbarItems.Add(new ToolbarItem { Text = "Save", Order = ToolbarItemOrder.Primary });
		}
		else
		{
			page.Content = new ScrollView
			{
				Content = new VerticalStackLayout
				{
					Padding = 24,
					Spacing = 16,
					Children =
					{
						new Button { Text = "Button 1" },
						new Button { Text = "Button 2" }
					}
				}
			};
		}

		var shell = new Shell { FlyoutBehavior = FlyoutBehavior.Disabled };
		shell.Items.Add(page);
		return new Window(shell);
	}
}
