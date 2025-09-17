import React from 'react';
import { NavigationContainer } from '@react-navigation/native';
import { createStackNavigator } from '@react-navigation/stack';
import { createBottomTabNavigator } from '@react-navigation/bottom-tabs';
import { StatusBar } from 'expo-status-bar';
import { SafeAreaProvider } from 'react-native-safe-area-context';

// Screens
import LoginScreen from './src/screens/LoginScreen';
import DashboardScreen from './src/screens/DashboardScreen';
import VideoScreen from './src/screens/VideoScreen';
import LibraryScreen from './src/screens/LibraryScreen';
import WalletScreen from './src/screens/WalletScreen';
import ProfileScreen from './src/screens/ProfileScreen';
import AdminDashboardScreen from './src/screens/AdminDashboardScreen';

// Components
import TabBarIcon from './src/components/TabBarIcon';
import LoadingScreen from './src/components/LoadingScreen';

// Hooks
import { useAuth } from './src/hooks/useAuth';
import { XPProvider } from './src/contexts/XPContext';
import { AuthProvider } from './src/contexts/AuthContext';

const Stack = createStackNavigator();
const Tab = createBottomTabNavigator();

function MainTabs() {
  return (
    <Tab.Navigator
      screenOptions={{
        tabBarStyle: {
          backgroundColor: '#0A0F1C',
          borderTopColor: '#1E293B',
          borderTopWidth: 1,
          height: 90,
          paddingBottom: 20,
          paddingTop: 10,
        },
        tabBarActiveTintColor: '#3B82F6',
        tabBarInactiveTintColor: '#64748B',
        headerShown: false,
      }}
    >
      <Tab.Screen
        name="Dashboard"
        component={DashboardScreen}
        options={{
          tabBarIcon: ({ color, size }) => (
            <TabBarIcon name="home" color={color} size={size} />
          ),
          tabBarLabel: 'Dashboard',
        }}
      />
      <Tab.Screen
        name="DataCollection"
        component={VideoScreen}
        options={{
          tabBarIcon: ({ color, size }) => (
            <TabBarIcon name="videocam" color={color} size={size} />
          ),
          tabBarLabel: 'Data Collection',
        }}
      />
      <Tab.Screen
        name="DatasetCuration"
        component={LibraryScreen}
        options={{
          tabBarIcon: ({ color, size }) => (
            <TabBarIcon name="folder" color={color} size={size} />
          ),
          tabBarLabel: 'Datasets',
        }}
      />
      <Tab.Screen
        name="Wallet"
        component={WalletScreen}
        options={{
          tabBarIcon: ({ color, size }) => (
            <TabBarIcon name="wallet" color={color} size={size} />
          ),
          tabBarLabel: 'Wallet',
        }}
      />
      <Tab.Screen
        name="Profile"
        component={ProfileScreen}
        options={{
          tabBarIcon: ({ color, size }) => (
            <TabBarIcon name="person" color={color} size={size} />
          ),
          tabBarLabel: 'Profile',
        }}
      />
    </Tab.Navigator>
  );
}

function Navigation() {
  const { user, loading } = useAuth();
  
  // BYPASS AUTH - Always show main app
  const bypassAuth = true;
  
  if (loading && !bypassAuth) { 
    return <LoadingScreen message="Initializing..." />; 
  }
  
  if (!user && !bypassAuth) {
    return (
      <Stack.Navigator
        screenOptions={{
          headerShown: false,
        }}
      >
        <Stack.Screen name="Login" component={LoginScreen} />
      </Stack.Navigator>
    );
  }

  return (
    <Stack.Navigator
      screenOptions={{
        headerShown: false,
      }}
    >
      <Stack.Screen name="MainTabs" component={MainTabs} />
      <Stack.Screen name="AdminDashboard" component={AdminDashboardScreen} />
    </Stack.Navigator>
  );
}

export default function App() {
  return (
    <SafeAreaProvider>
      <AuthProvider>
        <XPProvider>
          <NavigationContainer>
            <Navigation />
            <StatusBar style="light" />
          </NavigationContainer>
        </XPProvider>
      </AuthProvider>
    </SafeAreaProvider>
  );
}
